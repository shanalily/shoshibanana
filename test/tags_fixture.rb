# Builds the site plus synthetic, test-only posts in a temporary source copy, then
# writes the real generated Archive model for test/archive_filter_test.js.
# Run via script/test-tags (Docker); the output lives in ignored .tag-fixture/.
require "fileutils"
require "json"
require "nokogiri"
require "tmpdir"
require "uri"

ROOT = File.expand_path("..", __dir__)
OUT = File.join(ROOT, ".tag-fixture")
SPECIAL = %(C&C: <b>Café</b> "q" 日本 100%)

def post(src, date, title, tags)
  front = +"---\nlayout: post\ntitle: #{title.to_json}\ndate: #{date} 12:00:00 +0000\n"
  front << "tags: #{tags.to_json}\n" if tags
  File.write(File.join(src, "_posts", "#{date}-fixture.md"), front << "---\nBody.\n")
end

def check(cond, msg)
  raise msg unless cond
  puts "ok - #{msg}"
end

FileUtils.rm_rf(OUT)
Dir.mktmpdir do |src|
  %w[_config.yml Gemfile Gemfile.lock about.md archive.html index.md _includes _layouts _data assets].each do |f|
    FileUtils.cp_r(File.join(ROOT, f), src)
  end
  FileUtils.mkdir_p(File.join(src, "_posts"))
  post(src, "2026-03-01", "Book & Craft <i>", %w[books crafting])
  post(src, "2026-02-01", "Game post", %w[games])
  post(src, "2026-01-02", "Untagged post", nil)
  post(src, "2025-12-01", "Special tag post", [SPECIAL, "gardening"])
  ENV["BUNDLE_GEMFILE"] = File.join(ROOT, "Gemfile")
  system("bundle", "exec", "jekyll", "build", "--strict_front_matter", "-s", src,
         "-d", File.join(OUT, "site"), exception: true)
end

site = File.join(OUT, "site")
archive = Nokogiri::HTML5(File.read(File.join(site, "archive/index.html")))
options = archive.css("#tag-select option").map { |o| { "value" => o["value"], "text" => o.text } }
values = options.map { |o| o["value"] }
check(values.first == "", "All posts option comes first")
check(%w[books games crafting].all? { |t| values.include?(t) }, "books/games/crafting offered")
check(options.find { |o| o["value"] == "crafting" }["text"] == "crafting (1)", "counts shown")
check(values.include?("gardening") && values.include?(SPECIAL), "tags from post front matter discovered without code edits")
check(values.uniq == values, "no duplicate options")
check(archive.at_css("#tag-filter")["hidden"], "controls hidden until script runs")
check(archive.css("script[src]").map { |s| s["src"] } == ["/shoshibanana/assets/archive-filter.js"], "script routed under baseurl")
check(archive.css("script[src]").none? { |s| s.text.include?(SPECIAL) } && archive.css("b").empty?, "label text not injected as markup")

entries = archive.css(".archive-entry").map do |li|
  { "title" => li.at_css("a:not(.post-tag)").text, "dataTags" => li["data-tags"],
    "year" => li.ancestors(".archive-year").first.at_css("h2").text,
    "links" => li.css("a.post-tag").map { |a| { "text" => a.text, "href" => a["href"] } } }
end
check(entries.size == 4 && entries.map { |e| e["title"] } == ["Book & Craft <i>", "Game post", "Untagged post", "Special tag post"], "chronological archive entries preserved")
check(entries.find { |e| e["title"] == "Untagged post" }["links"].empty?, "untagged post has no tag links")
special = entries.last["links"].find { |l| l["text"] == SPECIAL }
check(special["href"].start_with?("/shoshibanana/archive/?tag=") && !special["href"].match?(/[ <>"]/) && URI.decode_www_form(URI(special["href"]).query).to_h["tag"] == SPECIAL, "special-character tag link encodes and round-trips")

post_page = Nokogiri::HTML5(File.read(Dir[File.join(site, "2026/03/01/*/index.html")].first))
plinks = post_page.css(".post-header a.post-tag").map { |a| [a.text, a["href"]] }
check(plinks == [["books", "/shoshibanana/archive/?tag=books"], ["crafting", "/shoshibanana/archive/?tag=crafting"]], "post page shows tag links to filtered archive")
untagged = Nokogiri::HTML5(File.read(Dir[File.join(site, "2026/01/02/*/index.html")].first))
check(untagged.css(".post-tags").empty?, "untagged post page has no tag list")

File.write(File.join(OUT, "model.json"), JSON.pretty_generate("options" => options, "entries" => entries, "special" => SPECIAL))
