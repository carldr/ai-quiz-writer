#!/usr/bin/env ruby
# frozen_string_literal: true

# Builds the page on which the user chooses a picture round's theme, items and
# images.
#
#   ruby scripts/picture_review.rb quizzes/2026-12-21
#
# The argument is the quiz directory. The script reads
# images/candidates/manifest.json in it and writes
# images/candidates/picture-review.html beside it. The work is in
# scripts/lib/picture_review_page.rb.

require_relative "lib/picture_review_page"

if __FILE__ == $PROGRAM_NAME
  dir = ARGV[0] or abort "usage: ruby scripts/picture_review.rb quizzes/YYYY-MM-DD"
  begin
    puts PictureReviewPage.build(File.join(dir, "images", "candidates"))
  rescue RenderError => e
    abort e.message
  end
end
