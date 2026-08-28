-- Generates a Talk page from the structured fields managed in /admin/.
-- The filter only changes CMS-managed documents (cms_structured: true).

local function text(value)
  if value == nil then return "" end
  return pandoc.utils.stringify(value)
end

local function escape_html(value)
  return tostring(value)
    :gsub("&", "&amp;")
    :gsub("<", "&lt;")
    :gsub(">", "&gt;")
    :gsub('"', "&quot;")
    :gsub("'", "&#39;")
end

local function heading(label)
  return pandoc.Header(2, { pandoc.Str(label) })
end

function Pandoc(doc)
  if text(doc.meta.cms_structured) ~= "true" then return doc end

  local seminar = text(doc.meta.seminar)
  local is_dag = seminar == "DAG"
  local seminar_path = is_dag and "dag" or "wall-crossing"
  local title = escape_html(text(doc.meta.title))
  local speaker = escape_html(text(doc.meta.speaker))
  local date = escape_html(text(doc.meta.date))
  local abstract = text(doc.meta.abstract)
  local note = text(doc.meta.lecture_note)

  local navigation = string.format(
    '<nav class="seminar-tabs" aria-label="Seminar navigation">' ..
    '<a class="seminar-tab%s" href="../../../dag/">DAG</a>' ..
    '<a class="seminar-tab%s" href="../../../wall-crossing/">Wall Crossing</a>' ..
    '</nav>',
    is_dag and " active" or "", is_dag and "" or " active"
  )
  local header = string.format(
    '<header class="talk-header"><p class="eyebrow">%s · TALK</p>' ..
    '<h1>%s</h1><p class="talk-meta">%s <span>·</span> %s</p></header>',
    escape_html(seminar), title, speaker, date
  )

  local abstract_blocks = { heading("Abstract") }
  if abstract ~= "" then
    table.insert(abstract_blocks, pandoc.Para({ pandoc.Str(abstract) }))
  else
    table.insert(abstract_blocks, pandoc.Para({ pandoc.Emph({ pandoc.Str("No abstract has been added.") }) }))
  end

  local note_blocks = { heading("Lecture Notes") }
  if note ~= "" then
    local note_html = string.format('<p><a class="note-download" href="%s" download>Download lecture notes (.tex)</a></p>', escape_html(note))
    table.insert(note_blocks, pandoc.RawBlock("html", note_html))
  else
    table.insert(note_blocks, pandoc.Para({ pandoc.Emph({ pandoc.Str("No lecture-note file has been uploaded.") }) }))
  end

  local board_blocks = { heading("Blackboard") }
  local images = {}
  if doc.meta.blackboard ~= nil then
    for _, item in ipairs(doc.meta.blackboard) do
      local image = text(item.image)
      if image ~= "" then
        table.insert(images, string.format('<a href="%s"><img src="%s" alt="Blackboard photograph"></a>', escape_html(image), escape_html(image)))
      end
    end
  end
  if #images > 0 then
    table.insert(board_blocks, pandoc.RawBlock("html", '<div class="board-gallery">' .. table.concat(images) .. '</div>'))
  else
    table.insert(board_blocks, pandoc.Para({ pandoc.Emph({ pandoc.Str("No images have been uploaded.") }) }))
  end

  local panel_blocks = {}
  for _, block in ipairs(abstract_blocks) do table.insert(panel_blocks, block) end
  for _, block in ipairs(note_blocks) do table.insert(panel_blocks, block) end
  for _, block in ipairs(board_blocks) do table.insert(panel_blocks, block) end

  doc.blocks = {
    pandoc.RawBlock("html", navigation),
    pandoc.RawBlock("html", header),
    pandoc.Div(panel_blocks, pandoc.Attr("", { "panel-tabset", "talk-panels" })),
  }
  return doc
end
