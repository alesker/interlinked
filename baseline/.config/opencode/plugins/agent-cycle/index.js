const selectable = (agent) => agent && !agent.hidden && agent.mode !== "subagent"

function prioritize(agents, order) {
  const remaining = new Map(agents.map((agent) => [agent.id, agent]))
  const preferred = []
  for (const id of order) {
    const agent = remaining.get(id)
    if (!selectable(agent)) continue
    preferred.push(agent)
    remaining.delete(id)
  }
  return [...preferred, ...remaining.values()]
}

export default {
  id: "interlinked.agent-cycle",
  async setup(ctx) {
    const { order = [] } = ctx.options
    if (!Array.isArray(order) || order.some((id) => typeof id !== "string" || id.length === 0)) {
      throw new TypeError("agent-cycle: options.order must be an array of non-empty agent IDs")
    }
    if (order.length === 0) return

    let stopped = false
    let registration
    let expectedDefault
    let generation = 0
    let pending = Promise.resolve()
    const reorder = async (observedGeneration) => {
      if (stopped || observedGeneration !== generation) return
      const { data } = await ctx.agent.list()
      if (stopped) return

      // The API puts the current default first, including its registry-order fallback.
      const [defaultAgent, ...others] = data.filter(selectable)
      if (expectedDefault !== undefined && defaultAgent?.id !== expectedDefault) {
        // Restore native order to read the default after a later transform changed it.
        await registration?.dispose()
        registration = undefined
        return
      }
      if (prioritize(others, order).every((agent, index) => agent === others[index])) return

      await registration?.dispose()
      if (stopped) return

      // Apply once, during registration. If OpenCode defers the rebuild in a
      // startup batch, wait for that catalog before reading the default again.
      let applying = true
      try {
        registration = await ctx.agent.transform((editor) => {
          if (!applying) return
          applying = false
          if (!selectable(editor.get(defaultAgent.id))) return

          expectedDefault = defaultAgent.id
          for (const agent of prioritize(editor.list(), [defaultAgent.id, ...order])) {
            editor.remove(agent.id)
            editor.update(agent.id, (draft) => {
              Object.assign(draft, agent)
            })
          }
        })
        if (applying) generation++
      } finally {
        applying = false
      }
    }

    // Config adds custom agents after local plugin setup. Defer the order check
    // until the registry rebuild finishes, even when only the options changed.
    await ctx.agent.transform(() => {
      expectedDefault = undefined
      const observedGeneration = generation
      pending = pending
        .then(() => reorder(observedGeneration))
        .catch((error) => {
          if (!stopped) console.error("[agent-cycle] Failed to update agent order", error)
        })
    })

    return async () => {
      stopped = true
      await pending
    }
  },
}
