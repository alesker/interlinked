import { BoxRenderable, InputRenderable, ScrollBoxRenderable, TextRenderable } from "@opentui/core"
import { onCleanup } from "solid-js"

const children = (node) => node?.getChildren().filter((child) => child.visible) ?? []
const titleNode = (label) => (label instanceof TextRenderable ? label.getTextChildren()[0] : undefined)
const titlecase = (name) => name.replace(/\b\w/g, (letter) => letter.toUpperCase())

function restore(title, { name, text }) {
  if (title.parent && title.children[0] === text) title.replace(name, 0)
}

// OpenCode v2.5.1 puts the metadata row last in the composer, above the footer.
function promptLabel(anchor) {
  const [border] = children(anchor.parent?.parent)
  const [composer] = children(border)
  const [metadata] = children(children(composer).at(-1))
  return children(metadata)[0]
}

function pickerLabels(input) {
  if (!(input instanceof InputRenderable)) return []
  const header = input.parent?.parent
  if (input.placeholder !== "Search agents") {
    if (input.placeholder !== "Search") return []
    // The legacy picker uses a separate title above its generic "Search" field.
    const heading = children(children(header)[0])[0]
    if (titleNode(heading)?.children[0] !== "Select agent") return []
  }

  const [, body] = children(header?.parent)
  const list = children(children(body)[0]).find((node) => node instanceof ScrollBoxRenderable)
  return children(list).map((option) => {
    const [row] = children(option)
    const label = children(row).at(-1)
    // The current design wraps each row with a selection bar.
    return label instanceof TextRenderable ? label : children(label).at(-1)
  })
}

export default {
  id: "interlinked.agent-icons",
  setup(ctx) {
    const { renderer } = ctx
    const anchors = new Map()
    const decorated = new Map()
    let icons = new Map()
    let request

    ctx.ui.slot({
      before: "prompt.footer",
      render(input) {
        const anchor = new BoxRenderable(renderer, { visible: false })
        anchors.set(anchor, input)
        onCleanup(() => anchors.delete(anchor))
        return anchor
      },
    })

    // v2.5.1 loads the TUI part without the options from the server plugin entry.
    const refresh = async () => {
      request?.abort()
      request = new AbortController()
      const { signal } = request
      try {
        const location = ctx.data.location.default()
        const documents = await ctx.client.config.get({ location }, { signal })
        if (signal.aborted) return
        const entry = documents
          .flatMap((doc) => doc.info?.plugins ?? [])
          .findLast((plugin) => (typeof plugin === "string" ? plugin : plugin.package) === "./cli-plugins/agent-icons")
        const mapping = entry?.options?.icons
        icons = new Map(
          mapping && typeof mapping === "object" && !Array.isArray(mapping)
            ? Object.entries(mapping).filter(([, icon]) => typeof icon === "string" && icon.trim())
            : [],
        )
        renderer.requestRender()
      } catch (error) {
        if (!signal.aborted) console.warn("[agent-icons] Failed to read the icon mapping", error)
      }
    }

    const promptIcon = (name, sessionID) => {
      const location = sessionID ? ctx.data.session.get(sessionID)?.location : ctx.location
      const agents = ctx.data.location.agent.list(location) ?? []
      // The rendered title can represent more than one agent ID, such as plan and Plan.
      const matching = agents.filter((agent) => agent.mode !== "subagent" && titlecase(agent.id) === name)
      if (matching.length === 1) return icons.get(matching[0].id)
    }

    const draw = async () => {
      if (!icons.size && !decorated.size) return
      const visible = new Set()
      const decorate = (label, promptInput) => {
        const title = titleNode(label)
        const display = title?.children[0]
        if (typeof display !== "string") return
        const previous = decorated.get(title)
        const name = display === previous?.text ? previous.name : display
        const icon = promptInput ? promptIcon(name, promptInput.sessionID) : icons.get(name)
        if (!icon) return
        visible.add(title)
        const text = `${icon} ${name}`
        if (text === display) return
        // Keep the text node in place so Solid can update it on the next selection.
        title.replace(text, 0)
        decorated.set(title, { name, text })
      }
      for (const [anchor, input] of anchors) {
        if (input.mode === "normal") decorate(promptLabel(anchor), input)
      }
      for (const label of pickerLabels(renderer.currentFocusedRenderable)) decorate(label)
      for (const [title, original] of decorated) {
        if (visible.has(title)) continue
        restore(title, original)
        decorated.delete(title)
      }
    }

    const stopConfig = ctx.data.on("config.updated", refresh)
    // An explicit reload rebuilds the server plugins without emitting config.updated.
    const stopPlugins = ctx.data.on("plugin.updated", refresh)
    renderer.setFrameCallback(draw)
    void refresh()
    return () => {
      stopConfig()
      stopPlugins()
      request.abort()
      renderer.removeFrameCallback(draw)
      for (const [title, original] of decorated) restore(title, original)
    }
  },
}
