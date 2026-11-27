#!/usr/bin/env ruby
# frozen_string_literal: true

# Builds the page on which the user chooses a picture round's theme, items and
# images.
#
#   ruby scripts/picture_review.rb quizzes/2026-12-21
#   ruby scripts/picture_review.rb quizzes/2026-12-21 replacement-big-birthday-21.json
#
# The first argument is the quiz directory. The script reads
# images/candidates/manifest.json in it and writes
# images/candidates/picture-review.html beside it. A second argument names
# another manifest in images/candidates/, and the page takes its name. The work
# is in scripts/lib/picture_review_page.rb.

require_relative "lib/picture_review_page"

if __FILE__ == $PROGRAM_NAME
  dir = ARGV[0] or abort "usage: ruby scripts/picture_review.rb quizzes/YYYY-MM-DD [manifest-name.json]"
  begin
    puts PictureReviewPage.build(File.join(dir, "images", "candidates"), ARGV[1] || "manifest.json")
  rescue RenderError => e
    abort e.message
  end
end
