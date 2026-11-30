-- Filter pandoc untuk versi DOCX buku panduan:
-- gambar SVG diganti PNG hasil render, kotak catatan memakai gaya Word,
-- setiap judul tingkat 1 mulai di halaman baru, judul "Bagian" diberi halaman sendiri.
local box_style = { catatan = "Catatan", peringatan = "Peringatan", belum = "Belum tersedia" }
local pagebreak = pandoc.RawBlock("openxml", '<w:p><w:r><w:br w:type="page"/></w:r></w:p>')

function Image(img)
  img.src = img.src:gsub("^gambar/(.-)%.svg$", "PNG_DIR/%1.png")
  return img
end

function Div(div)
  for _, c in ipairs(div.classes) do
    if box_style[c] then
      div.attributes["custom-style"] = box_style[c]
      return div
    end
  end
end

function CodeBlock(cb)
  if cb.classes:includes("text") then
    cb.attributes["custom-style"] = "Contoh keluaran"
  end
  return cb
end

function Header(h)
  if h.level == 1 then
    return { pagebreak, h }
  end
end
