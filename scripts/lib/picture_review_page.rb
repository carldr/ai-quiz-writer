# frozen_string_literal: true

require "json"

require_relative "quiz"

# Turns a candidates directory into the picture review page.
#
# The directory holds manifest.json and the candidate images it names. The
# manifest lists the themes, each theme's items, and each item's candidates:
#
#   {"needed": 15,
#    "themes": [{"slug": "big-birthday", "name": "The Big Birthday Round",
#                "items": [{"id": "01", "answer": "Rocky", "chance": 95,
#                           "candidates": ["big-birthday-01-a.jpg"]}]}]}
#
# Candidate paths are relative to the directory. The page is one HTML file with
# its stylesheet, script and data inlined. It refers to the images by relative
# path, so it must stay in the candidates directory.
module PictureReviewPage
  ASSET_DIR = File.expand_path("../render", __dir__)

  # Reads manifest_name in candidates_dir, writes the page beside it, and
  # returns the page's path. The page for manifest.json is picture-review.html.
  # The page for any other manifest takes that manifest's name, so a page for a
  # replacement item does not overwrite the full review. Raises RenderError
  # when the manifest is missing or invalid, or names a file that is not there.
  def self.build(candidates_dir, manifest_name = "manifest.json")
    manifest = read_manifest(File.join(candidates_dir, manifest_name))
    check_theme_slugs(manifest)
    check_items_have_candidates(manifest)
    check_candidate_files(manifest, candidates_dir)

    page_name = if manifest_name == "manifest.json"
                  "picture-review.html"
                else
                  "#{File.basename(manifest_name, ".json")}.html"
                end
    path = File.join(candidates_dir, page_name)
    File.write(path, page_html(manifest))
    path
  end

  def self.read_manifest(manifest_path)
    raise RenderError, "no manifest at #{manifest_path}" unless File.exist?(manifest_path)

    JSON.parse(File.read(manifest_path))
  rescue JSON::ParserError => e
    raise RenderError, "#{manifest_path} is not valid JSON: #{e.message}"
  end

  # The copied choices start each line with the theme slug, so two themes with
  # one slug would give lines that cannot be told apart.
  def self.check_theme_slugs(manifest)
    slugs = manifest.fetch("themes").map { |theme| theme.fetch("slug") }
    repeated = slugs.select { |slug| slugs.count(slug) > 1 }.uniq
    raise RenderError, "theme slug used more than once: #{repeated.join(", ")}" unless repeated.empty?
  end

  # An item without candidates would copy a pick of "a" for a file that is not
  # there.
  def self.check_items_have_candidates(manifest)
    empty = manifest.fetch("themes").flat_map do |theme|
      theme.fetch("items").select { |item| item.fetch("candidates").empty? }
                          .map { |item| "#{theme.fetch("slug")}-#{item.fetch("id")}" }
    end
    raise RenderError, "items without candidates: #{empty.join(", ")}" unless empty.empty?
  end

  def self.check_candidate_files(manifest, candidates_dir)
    missing = manifest.fetch("themes").flat_map { |theme| theme.fetch("items") }
                      .flat_map { |item| item.fetch("candidates") }
                      .map { |name| File.join(candidates_dir, name) }
                      .reject { |path| File.exist?(path) }
    raise RenderError, "candidate files not found:\n#{missing.join("\n")}" unless missing.empty?
  end

  # A "<" in the data can end the script element early, as in "</script>" or
  # "<!--<script>". The JSON therefore writes every "<" as "<", which
  # JavaScript reads as the same character.
  def self.page_html(manifest)
    data = JSON.generate(manifest).gsub("<", "\\u003c")
    <<~HTML
      <!DOCTYPE html>
      <html><head><meta charset="utf-8"><title>Picture review</title>
      <style>#{File.read(File.join(ASSET_DIR, "picture-review.css"))}</style></head>
      <body class="picture-review-body">
      <div class="theme-selector" id="theme-selector"><span>Round theme:</span></div>
      <div class="review-layout">
        <div id="item-list"></div>
        <div class="preview">
          <h2 class="preview-title">Picture sheet with these picks</h2>
          <div class="picture-grid" id="picture-grid"></div>
          <div class="preview-count" id="preview-count"></div>
          <button class="copy-button" id="copy-button">Copy choices</button>
          <textarea class="choices-text" id="choices-text" readonly></textarea>
        </div>
      </div>
      <script>const pictureReviewData = #{data};</script>
      <script>#{File.read(File.join(ASSET_DIR, "picture-review.js"))}</script>
      </body></html>
    HTML
  end
end
