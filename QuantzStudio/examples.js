const start = `<!doctype html>
<meta charset="utf-8">
<style>
  * { box-sizing: border-box }
  body { margin: 0; min-height: 100vh; display: grid;
    place-items: center; background: #101c25; color: white;
    font: 4vw system-ui, sans-serif }
  main { width: 82vw }
  small { font: bold 2.5vw monospace; color: #b7f287;
    letter-spacing: .18em; text-transform: uppercase }
  h1 { margin: .18em 0; font-size: 10vw;
    letter-spacing: -.06em; line-height: 1.1; overflow-wrap: anywhere }
  #time { font-size: 16vw; font-variant-numeric: tabular-nums }
  #date { color: #acbcca }
  .meter { display:flex; justify-content:space-between;
    border-top:1px solid #ffffff28; padding: 2.8vw 0 }
</style>
`
export const templates = {
 'workbench.html': start+`<main>
  <small>QUANTZ / LOCAL TIME</small>
  <h1 id="time"></h1>
  <div id="date"></div>
</main>
<script>
  function tick() {
    const now = new Date()
    document.querySelector('#time').textContent =
      now.toLocaleTimeString([], { hour12: false })
    document.querySelector('#date').textContent =
      now.toLocaleDateString([], { dateStyle: 'full' })
  }
  tick()
  setInterval(tick, 1000)
</script>`,
 'telemetry.html': start+`<main>
  <small>LIVE TELEMETRY</small>
  <h1 id="title">Select a board</h1>
  <div id="meters"></div>
</main>
<script>
  const fields = [
    ['CPU temperature', 'cpu', ' °C'],
    ['CPU load', 'usage', '%'],
    ['Memory', 'memory', '%'],
    ['Storage', 'disk', '%'],
    ['Input power', 'watts', ' W']
  ]
  addEventListener('message', event => {
    const m = event.data?.quantz
    if (event.source !== parent || !m) return
    document.querySelector('#title').textContent =
      m.name || 'Select a board'
    const body = document.querySelector('#meters')
    body.replaceChildren()
    for (const [title,key,unit] of fields) {
      const row = document.createElement('div')
      row.className = 'meter'
      const value = document.createElement('b')
      value.textContent = m[key] == null ? '—' : m[key]+unit
      row.append(title, value)
      body.append(row)
    }
  })
</script>`,
 'message.html': start+`<main>
  <small>QUANTZ / NOTICE</small>
  <h1>Welcome to the lab.</h1>
  <div>Workstation 01</div>
</main>`,
 'script.py': '# Save Python source to your Quantz Studio folder.\n\ndef main():\n    print("Hello, Quantz!")\n\nif __name__ == "__main__":\n    main()\n'
}
