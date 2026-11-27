require "minitest/autorun"
require "fileutils"
require "open3"
require "tmpdir"
require_relative "../scripts/picture_review"
require_relative "../scripts/lib/cli"

PICTURE_REVIEW_FIXTURE_DIR = File.expand_path("fixture/candidates", __dir__)

class PictureReviewPageTest < Minitest::Test
  # Copies the fixture to a temporary directory, so a test can build the page or
  # break the fixture without changing the checked-in files.
  def with_candidates_copy
    Dir.mktmpdir do |tmp|
      candidates_dir = File.join(tmp, "candidates")
      FileUtils.cp_r(PICTURE_REVIEW_FIXTURE_DIR, candidates_dir)
      yield candidates_dir
    end
  end

  def test_build_writes_page_beside_manifest
    with_candidates_copy do |dir|
      path = PictureReviewPage.build(dir)
      assert_equal File.join(dir, "picture-review.html"), path
      assert File.exist?(path)
    end
  end

  def test_page_references_every_candidate
    with_candidates_copy do |dir|
      html = File.read(PictureReviewPage.build(dir))
      %w[film-01-a.png film-01-b.png film-01-c.png film-02-a.png film-02-b.png actor-01-a.png].each do |name|
        assert_includes html, name
      end
    end
  end

  def test_missing_candidate_file_is_an_error_naming_it
    with_candidates_copy do |dir|
      File.delete(File.join(dir, "film-02-b.png"))
      error = assert_raises(RenderError) { PictureReviewPage.build(dir) }
      assert_includes error.message, "film-02-b.png"
    end
  end

  def test_repeated_theme_slug_is_an_error
    with_candidates_copy do |dir|
      manifest_path = File.join(dir, "manifest.json")
      manifest = JSON.parse(File.read(manifest_path))
      manifest["themes"][1]["slug"] = "film"
      File.write(manifest_path, JSON.generate(manifest))
      error = assert_raises(RenderError) { PictureReviewPage.build(dir) }
      assert_includes error.message, "film"
    end
  end

  def test_missing_manifest_is_an_error_naming_the_path
    Dir.mktmpdir do |dir|
      error = assert_raises(RenderError) { PictureReviewPage.build(dir) }
      assert_includes error.message, File.join(dir, "manifest.json")
    end
  end

  def test_invalid_manifest_json_is_an_error_naming_the_path
    with_candidates_copy do |dir|
      File.write(File.join(dir, "manifest.json"), "{ not json")
      error = assert_raises(RenderError) { PictureReviewPage.build(dir) }
      assert_includes error.message, File.join(dir, "manifest.json")
    end
  end

  def test_script_end_tag_in_data_is_escaped
    with_candidates_copy do |dir|
      html = File.read(PictureReviewPage.build(dir))
      assert_equal html.scan("<script>").size, html.scan("</script>").size
      assert_includes html, "\\u003c/script>"
    end
  end

  # An HTML comment opener followed by a script tag changes how the browser
  # finds the end of the data's script element.
  def test_page_in_chrome_survives_a_comment_and_script_tag_in_an_answer
    skip "no Chrome at #{Cli::CHROME}" unless File.exist?(Cli::CHROME)
    with_candidates_copy do |dir|
      edit_manifest(dir) { |manifest| manifest["themes"][0]["items"][1]["answer"] = "<!--<script> title" }
      dom = chrome_dom(PictureReviewPage.build(dir))
      assert_includes dom, "2 kept of 2 needed"
    end
  end

  # Items kept beyond the number needed are spares, so the count is red only
  # when too few are kept.
  def test_page_in_chrome_marks_the_count_short_only_below_needed
    skip "no Chrome at #{Cli::CHROME}" unless File.exist?(Cli::CHROME)
    with_candidates_copy do |dir|
      edit_manifest(dir) { |manifest| manifest["needed"] = 1 }
      dom = chrome_dom(PictureReviewPage.build(dir))
      assert_includes dom, %(<div class="preview-count" id="preview-count">2 kept of 1 needed</div>)
    end
  end

  def test_item_without_candidates_is_an_error_naming_it
    with_candidates_copy do |dir|
      edit_manifest(dir) { |manifest| manifest["themes"][0]["items"][1]["candidates"] = [] }
      error = assert_raises(RenderError) { PictureReviewPage.build(dir) }
      assert_includes error.message, "film-02"
    end
  end

  # A page for one replacement item must not overwrite the full review.
  def test_build_from_another_manifest_writes_a_page_named_after_it
    with_candidates_copy do |dir|
      full_page = PictureReviewPage.build(dir)
      full_page_text = File.read(full_page)
      FileUtils.cp(File.join(dir, "manifest.json"), File.join(dir, "replacement-film-03.json"))
      path = PictureReviewPage.build(dir, "replacement-film-03.json")
      assert_equal File.join(dir, "replacement-film-03.html"), path
      assert File.exist?(path)
      assert_equal full_page_text, File.read(full_page)
    end
  end

  def edit_manifest(dir)
    manifest_path = File.join(dir, "manifest.json")
    manifest = JSON.parse(File.read(manifest_path))
    yield manifest
    File.write(manifest_path, JSON.generate(manifest))
  end

  def chrome_dom(path)
    dom, = Open3.capture2(Cli::CHROME, "--headless=new", "--allow-file-access-from-files",
                          "--virtual-time-budget=3000", "--dump-dom", "file://#{path}",
                          err: File::NULL)
    dom
  end

  def test_page_in_chrome_shows_answers_and_default_choices
    skip "no Chrome at #{Cli::CHROME}" unless File.exist?(Cli::CHROME)
    with_candidates_copy do |dir|
      path = PictureReviewPage.build(dir)
      dom, = Open3.capture2(Cli::CHROME, "--headless=new", "--allow-file-access-from-files",
                            "--virtual-time-budget=3000", "--dump-dom", "file://#{path}",
                            err: File::NULL)
      assert_includes dom, "Harry Potter and the Philosopher's Stone"
      assert_includes dom, "A &lt;/script&gt; &amp; &lt;b&gt;bold&lt;/b&gt; title"
      assert_includes dom, "Theme: The Big Birthday Round"
      assert_includes dom, "film-01 Harry Potter and the Philosopher's Stone: a"
      assert_includes dom, "film-02 A &lt;/script&gt; &amp; &lt;b&gt;bold&lt;/b&gt; title: a"
      assert_includes dom, "2 kept of 2 needed"
    end
  end

  # Clicks candidate b of item 01, drops item 02, comments on item 01, then
  # switches theme and back. The copied text must still hold every choice.
  def test_page_in_chrome_keeps_choices_across_a_theme_switch
    skip "no Chrome at #{Cli::CHROME}" unless File.exist?(Cli::CHROME)
    with_candidates_copy do |dir|
      path = PictureReviewPage.build(dir)
      clicks = <<~JS
        <script>
          document.querySelectorAll(".item-row")[0].querySelectorAll(".candidate")[1].click();
          document.querySelectorAll(".item-row")[1].querySelector(".item-drop-button").click();
          const comment = document.querySelectorAll(".item-row")[0].querySelector(".item-comment");
          comment.value = "crop wider";
          comment.dispatchEvent(new Event("input"));
          const radios = document.querySelectorAll(".theme-option input");
          radios[1].click();
          radios[0].click();
        </script>
      JS
      File.write(path, File.read(path).sub("</body>", "#{clicks}</body>"))
      dom, = Open3.capture2(Cli::CHROME, "--headless=new", "--allow-file-access-from-files",
                            "--virtual-time-budget=3000", "--dump-dom", "file://#{path}",
                            err: File::NULL)
      assert_includes dom, "film-01 Harry Potter and the Philosopher's Stone: b — crop wider"
      assert_includes dom, "film-02 A &lt;/script&gt; &amp; &lt;b&gt;bold&lt;/b&gt; title: drop"
      assert_includes dom, "1 kept of 2 needed"
    end
  end
end
