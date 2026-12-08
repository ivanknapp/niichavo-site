#!/usr/bin/env ruby
# Локальный просмотр сайта без установки Jekyll: те же Liquid и kramdown (GFM), что у GitHub Pages.
# Один раз: gem install --user-install --no-document liquid:4.0.4 kramdown:2.4.0 kramdown-parser-gfm:1.1.0
# Сборка:   ruby preview.rb   → страницы в _site/
# Просмотр: python3 -m http.server 4000 --bind 127.0.0.1 --directory _site  → http://127.0.0.1:4000/

require "yaml"
require "fileutils"
require "liquid"
require "kramdown"
require "kramdown-parser-gfm"

ROOT = __dir__
OUT = File.join(ROOT, "_site")
PREVIEW_URL = "http://127.0.0.1:4000"
FRONT_MATTER = /\A---\s*\n(.*?)\n---\s*\n(.*)\z/m

# Фильтры адресов Jekyll
module UrlFilters
  def relative_url(input)
    "#{@context.registers[:site]['baseurl']}#{input}"
  end

  def absolute_url(input)
    site = @context.registers[:site]
    "#{site['url']}#{site['baseurl']}#{input}"
  end
end
Liquid::Template.register_filter(UrlFilters)

site = YAML.load_file(File.join(ROOT, "_config.yml"))
site["url"] = PREVIEW_URL
site["baseurl"] = ""
layout = Liquid::Template.parse(File.read(File.join(ROOT, "_layouts", "default.html")))

FileUtils.rm_rf(OUT)
Dir[File.join(ROOT, "*.md")].sort.each do |path|
  next if File.basename(path) == "README.md"

  text = File.read(path)
  match = FRONT_MATTER.match(text)
  page = match ? (YAML.safe_load(match[1]) || {}) : {}
  body = match ? match[2] : text

  assigns = { "site" => site, "page" => page }
  options = { registers: { site: site } }
  markdown = Liquid::Template.parse(body).render!(assigns, options)
  content = Kramdown::Document.new(markdown, input: "GFM", hard_wrap: false).to_html
  html = layout.render!(assigns.merge("content" => content), options)

  permalink = page["permalink"] || "/#{File.basename(path, '.md')}/"
  dest = File.join(OUT, permalink, "index.html")
  FileUtils.mkdir_p(File.dirname(dest))
  File.write(dest, html)
  puts "#{PREVIEW_URL}#{permalink}"
end
