const hud = document.getElementById('hud')

// textContent only: player names are untrusted.
function pill(text, className = '') {
  const node = document.createElement('div')
  node.className = `pill ${className}`
  node.textContent = text
  return node
}

window.addEventListener('message', ({ data }) => {
  hud.hidden = !data.visible
  if (!data.visible) return
  const talkers = Array.isArray(data.talkers) ? data.talkers : []
  const range = pill(data.muted ? data.mutedText : data.range, data.muted ? 'muted' : data.speaking ? 'on' : '')
  for (let i = 1; i <= data.steps; i++) {
    const dot = document.createElement('span')
    dot.className = i <= data.step ? 'dot lit' : 'dot'
    range.append(dot)
  }
  hud.replaceChildren(
    ...talkers.map(name => pill(name, 'on')),
    ...(data.call ? [pill(data.call)] : []),
    ...(data.radio ? [pill(data.radio, data.transmitting ? 'on' : '')] : []),
    range)
})
