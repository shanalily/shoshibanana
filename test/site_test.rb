# Offline checks against the actual production build, not the source templates.
require "nokogiri"
require "uri"
require "pathname"

ROOT = Pathname.new(File.expand_path("../_site", __dir__))
ORIGIN = "https://shanalily.github.io"
BASE = "/shoshibanana/"

$assertions = 0
def check(condition, message)
  raise message unless condition
  $assertions += 1
end

def document(path)
  Nokogiri::HTML5(ROOT.join(path).read)
end

def check_link(value, current_path)
  return if value.nil? || value.empty? || value.start_with?("#", "mailto:", "tel:")

  uri = URI.join("#{ORIGIN}#{BASE}#{current_path}", value)
  return unless uri.host == URI(ORIGIN).host

  check(uri.path.start_with?(BASE), "Link escapes project baseurl: #{value} in #{current_path}")
  relative = URI::DEFAULT_PARSER.unescape(uri.path.delete_prefix(BASE))
  target = ROOT.join(relative).cleanpath
  check(target.to_s.start_with?("#{ROOT}/") || target == ROOT, "Unsafe link: #{value}")
  target = target.join("index.html") if target.directory?
  check(target.file?, "Broken internal link: #{value} in #{current_path}")
  if uri.fragment && !uri.fragment.empty? && target.extname == ".html"
    ids = Nokogiri::HTML5(target.read).css("[id]").map { |node| node["id"] }
    check(ids.include?(URI::DEFAULT_PARSER.unescape(uri.fragment)), "Missing anchor: #{value}")
  end
end

%w[index.html about/index.html archive/index.html 404.html feed.xml assets/main.css
   assets/fonts/unifrakturmaguntia/UnifrakturMaguntia-Book.ttf
   assets/fonts/unifrakturmaguntia/OFL.txt assets/images/profile-picture.jpg].each do |path|
  check(ROOT.join(path).file?, "Missing output: #{path}")
end

html_files = ROOT.glob("**/*.html")
html_files.each do |file|
  path = file.relative_path_from(ROOT).to_s
  doc = document(path)
  check(doc.at_css("html")["lang"] == "en", "Missing language: #{path}")
  check(doc.at_css('meta[name="viewport"]'), "Missing mobile viewport: #{path}")
  check(doc.at_css("main") && (doc.at_css("h1") || (path == "index.html" && doc.at_css(".site-title"))), "Missing main landmark or heading: #{path}")
  check(!doc.at_css("title").text.strip.empty?, "Missing title: #{path}")
  check(doc.css("script").all? { |node| node["type"] == "application/ld+json" || (path == "archive/index.html" && node["src"] == "#{BASE}assets/archive-filter.js") }, "Unexpected JavaScript: #{path}")
  check(doc.at_css('nav[aria-label="Main navigation"]'), "Missing labeled navigation: #{path}")
  check(doc.css('nav input[type="checkbox"]').empty?, "Navigation must not depend on a hidden checkbox: #{path}")
  doc.css("img").each { |img| check(img.key?("alt"), "Missing image alternative: #{path}") }
  doc.css("a[href], link[href], [src]").each do |node|
    check_link(node["href"] || node["src"], path)
  end
end

css = ROOT.join("assets/main.css").read
check(css.include?("flex-wrap: wrap"), "Header must wrap on small screens")
check(css.include?("a:focus-visible"), "Missing visible keyboard focus style")
css.scan(/url\(["']?([^\)"']+)["']?\)/).flatten.each { |url| check_link(url, "assets/main.css") }

def luminance(hex)
  hex.scan(/../).map { |c| v = c.to_i(16) / 255.0; v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4 }
     .zip([0.2126, 0.7152, 0.0722]).sum { |v, w| v * w }
end
def contrast(a, b)
  hi, lo = [luminance(a), luminance(b)].max, [luminance(a), luminance(b)].min
  (hi + 0.05) / (lo + 0.05)
end
check(css =~ /a,\s*a:visited[^{]*\{\s*color:\s*#c2410c/i, "Links must be orange")
check(css =~ /a:hover[^{]*\{\s*color:\s*#9a3412/i, "Hover/focus must be darker orange")
check(css !~ /#6f2da8|#45136a/i, "Purple link colors remain")
check(contrast("c2410c", "ffffff") >= 4.5 && contrast("9a3412", "ffffff") >= 4.5, "Orange links lack contrast")

img = document("about/index.html").at_css("img.profile-picture")
check(img && img["src"] == "#{BASE}assets/images/profile-picture.jpg" && img["alt"] == "Profile picture", "Missing About profile picture")
jpg = ROOT.join("assets/images/profile-picture.jpg").binread
check(jpg.start_with?("\xFF\xD8".b) && jpg.bytesize < 300_000, "Profile image must be an optimized JPEG")
check(!jpg.include?("Exif") && !jpg.include?("http://ns.adobe.com/xap") && !jpg.include?("Photoshop 3.0"), "Profile image retains metadata")
w, h = jpg.unpack("C*").each_cons(9).find { |m| m[0] == 0xFF && [0xC0, 0xC2].include?(m[1]) }.then { |m| [m[7] * 256 + m[8], m[5] * 256 + m[6]] }
check([img["width"].to_i, img["height"].to_i] == [w, h], "Image dimensions differ from markup")

home = document("index.html")
archive = document("archive/index.html")
about = document("about/index.html").at_css(".post-content")
check(about.at_css("p").text.strip == "A place to post about work, hobbies, and misc. things I like. I love reading but am averse to writing. Expect many lists.", "About text differs from the owner's supplied copy")
check(about.css("figcaption a").any? { |a| a["href"] == "https://viewfinders.io/author/deirdre-malfatto/" }, "Missing photo credit link")
check(home.css(".post-content p, .home p, main p").map { |p| p.text.strip }.include?("And now for something completely different.") && !home.text.include?("Welcome to LadyMage"), "Wrong homepage intro")
check(home.css("h1, h2.page-heading").none? { |h| h.text.strip == "Non Sequitor" }, "Duplicate homepage branding")
check(home.css("h1, h2, h3").none? { |h| h.text.strip == "Non Sequitor" } && home.at_css(".site-header .site-title").text.strip == "Non Sequitor", "Redundant homepage footer title heading")
check(home.at_css("footer .p-name") && home.at_css("footer").text.include?("100% vibe-coded"), "Footer details missing")
check(home.at_css("title").text.strip.start_with?("Non Sequitor") && home.at_css('meta[property="og:site_name"]')["content"] == "Non Sequitor", "Wrong site title metadata")
check(Nokogiri::XML(ROOT.join("feed.xml").read).at_xpath("//*[local-name()='feed']/*[local-name()='title']").text == "Non Sequitor", "Wrong feed title")
links = about.css("a").to_h { |a| [a.text.strip, a["href"]] }
check(links["LinkedIn"] == "https://www.linkedin.com/in/shoshana-malfatto-618331116/" && links["Goodreads"] == "https://www.goodreads.com/user/show/16203694-shoshana", "Wrong About profile links")
check(home.at_css('meta[name="description"]')["content"] == "100% vibe-coded", "Wrong site description")
%w[/about/ /archive/].each do |path|
  check(home.css("nav a").any? { |a| a["href"] == "#{BASE.chomp('/')}#{path}" }, "Missing navigation: #{path}")
end
check(home.at_css('link[rel="canonical"]')["href"] == "#{ORIGIN}#{BASE}", "Wrong canonical home URL")
check(home.at_css('link[type="application/atom+xml"]')["href"] == "#{ORIGIN}#{BASE}feed.xml", "Wrong feed discovery URL")
check(home.at_css('link[rel="stylesheet"]')["href"] == "#{BASE}assets/main.css", "Wrong stylesheet path")

feed = Nokogiri::XML(ROOT.join("feed.xml").read) { |config| config.strict.nonet }
ns = { "atom" => "http://www.w3.org/2005/Atom" }
entries = feed.xpath("/atom:feed/atom:entry", ns)
check(!entries.empty?, "Expected at least one published post")
entries.each do |entry|
  url = entry.at_xpath("atom:link[@rel='alternate']", ns)["href"]
  check(url.start_with?("#{ORIGIN}#{BASE}"), "Wrong post URL in feed: #{url}")
  check_link(url, "feed.xml")
  check(home.css("a").any? { |a| a["href"] == URI(url).path }, "Post missing from home: #{url}")
  check(archive.css("a").any? { |a| a["href"] == URI(url).path }, "Post missing from archive: #{url}")
  content = Nokogiri::HTML5.fragment(entry.at_xpath("atom:content", ns).text)
  content.css("a[href], [src]").each { |node| check_link(node["href"] || node["src"], URI(url).path.delete_prefix(BASE)) }
end

# Fail closed on accidental source, operational files, credentials, or symlinks.
# This is a guardrail, not a substitute for reviewing everything made public.
ROOT.glob("**/*", File::FNM_DOTMATCH).each do |file|
  next if file.basename.to_s == "."
  check(!file.symlink?, "Symlink in published artifact: #{file}")
  next if file.directory?
  path = file.relative_path_from(ROOT).to_s
  check(path !~ %r{(^|/)[._]|README|Gemfile|script/|test/|vendor/}i, "Non-site file published: #{path}")
  font_license = path == "assets/fonts/unifrakturmaguntia/OFL.txt"
  check(font_license || path == "assets/archive-filter.js" || %w[.html .css .xml .svg .png .jpg .jpeg .gif .webp .ico .ttf .woff .woff2].include?(file.extname), "Unexpected artifact file: #{path}")
  next unless %w[.html .css .xml .svg .js].include?(file.extname)
  text = file.read
  check(text !~ /BEGIN (?:RSA |OPENSSH |EC )?PRIVATE KEY|github_pat_|ghp_[A-Za-z0-9]{36}|\/home\/|@users\.noreply\.github\.com/, "Possible private data in #{path}")
end
puts "Site checks passed (#{$assertions} assertions; #{html_files.length} HTML pages; #{entries.length} feed entries)."
