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

  # Writes picture-review.html into candidates_dir and returns its path.
  # Raises RenderError when the manifest is missing or invalid, or names a file
  # that is not there.
  def self.build(candidates_dir)
    manifest = read_manifest(File.join(candidates_dir, "manifest.json"))
    check_theme_slugs(manifest)
    check_candidate_files(manifest, candidates_dir)

    path = File.join(candidates_dir, "picture-review.html")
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

  def self.check_candidate_files(manifest, candidates_dir)
    missing = manifest.fetch("themes").flat_map { |theme| theme.fetch("items") }
                      .flat_map { |item| item.fetch("candidates") }
                      .map { |name| File.join(candidates_dir, name) }
                      .reject { |path| File.exist?(path) }
    raise RenderError, "candidate files not found:\n#{missing.join("\n")}" unless missing.empty?
  end

  # A "</" in the data would end the script element early, so the JSON writes
  # it as "<\/", which JavaScript reads as the same two characters.
  def self.page_html(manifest)
    data = JSON.generate(manifest).gsub("</", "<\\/")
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
