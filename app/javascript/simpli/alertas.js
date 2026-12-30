// Avisos da central: consulta o servidor a cada 15 s, atualiza contadores, toca som no presencial e notifica.
// Roda depois do <body> existir (o script carrega no <head>).
document.addEventListener("DOMContentLoaded", () => {
  const corpo = document.body
  const url = corpo.dataset.avisosUrl
  if (!url) return
  const operador = corpo.dataset.operador === "1"
  let ultimo = null
  let audio = null

  const somLigado = () => localStorage.getItem("simpli-alertas") === "1"

  function bip(vezes) {
    try {
      audio = audio || new (window.AudioContext || window.webkitAudioContext)()
      if (audio.state === "suspended") audio.resume()
      for (let i = 0; i < vezes; i++) {
        const o = audio.createOscillator(); const g = audio.createGain()
        o.type = "sine"; o.frequency.value = i % 2 ? 660 : 880
        g.gain.setValueAtTime(0.0001, audio.currentTime + i * 0.35)
        g.gain.exponentialRampToValueAtTime(0.4, audio.currentTime + i * 0.35 + 0.02)
        g.gain.exponentialRampToValueAtTime(0.0001, audio.currentTime + i * 0.35 + 0.3)
        o.connect(g).connect(audio.destination)
        o.start(audio.currentTime + i * 0.35); o.stop(audio.currentTime + i * 0.35 + 0.32)
      }
    } catch (_) {}
  }

  // Som só no horário do escritório (seg–sex, 8h–19h); o pedido entra na fila de qualquer jeito.
  function noHorario() {
    const d = new Date(); const dia = d.getDay(); const h = d.getHours()
    return dia >= 1 && dia <= 5 && h >= 8 && h < 19
  }

  function notificar(ev) {
    if (!("Notification" in window) || Notification.permission !== "granted") return
    const n = new Notification(ev.titulo, { body: ev.texto || "", tag: "simpli-" + ev.id, requireInteraction: !!ev.presencial })
    n.onclick = () => { window.focus(); window.location = ev.url }
  }

  function contadores(c) {
    document.querySelectorAll(".js-badge-fila").forEach((b) => { b.textContent = c.fila > 0 ? c.fila : "" })
    document.querySelectorAll(".js-badge-retornos").forEach((b) => { b.textContent = c.retornos > 0 ? c.retornos : "" })
    document.querySelectorAll(".js-badge-correcoes").forEach((b) => { b.textContent = c.correcoes > 0 ? c.correcoes : "" })
  }

  async function atualizarFila() {
    const lista = document.querySelector(".js-fila")
    if (!lista) return
    const r = await fetch(lista.dataset.url, { headers: { Accept: "text/html" }, credentials: "same-origin" })
    if (r.ok) lista.innerHTML = await r.text()
  }

  // Alguém está digitando num formulário da tela: não troca o conteúdo debaixo da pessoa.
  let editando = false
  document.addEventListener("input", (e) => { if (e.target.closest("turbo-frame[data-atualiza] form")) editando = true })
  document.addEventListener("turbo:submit-end", () => { editando = false })
  document.addEventListener("turbo:frame-load", () => { editando = false })

  // Atualiza sem recarregar: a ficha aberta (só se for o pedido mexido), listas e a fila.
  function recarregar(quadro) { quadro.src ? quadro.reload() : (quadro.src = quadro.dataset.atualiza) }

  function atualizarTelas(alterados) {
    if (!alterados.length || editando) return
    document.querySelectorAll("turbo-frame[data-atualiza]").forEach((quadro) => {
      const id = Number(quadro.id.split("_").pop())
      if (quadro.dataset.lista || alterados.includes(id)) recarregar(quadro)
    })
    atualizarFila()
  }

  async function consultar() {
    try {
      const q = ultimo === null ? "?inicio=1" : `?desde=${ultimo}`
      const r = await fetch(url + q, { headers: { Accept: "application/json" }, credentials: "same-origin" })
      if (!r.ok) return
      const dados = await r.json()
      contadores(dados.contadores)
      const eventos = dados.eventos || []
      if (eventos.length) {
        const presencial = eventos.some((e) => e.presencial)
        if (presencial && somLigado() && noHorario()) bip(6)
        eventos.forEach(notificar)
        atualizarFila()
      }
      atualizarTelas(dados.alterados || [])
      ultimo = dados.ultimo
    } catch (_) {}
  }

  function mostrarEstado() {
    const caixa = document.querySelector(".js-estado-alertas")
    if (!caixa) return
    const ligado = somLigado() && (!("Notification" in window) || Notification.permission === "granted")
    caixa.classList.toggle("ligado", ligado)
    caixa.querySelector("i").className = ligado ? "bi bi-bell-fill" : "bi bi-bell-slash"
    caixa.querySelector("span").textContent = ligado ? "Alertas ligados" : "Alertas desligados"
    const botao = caixa.querySelector(".js-ativar-alertas")
    if (botao) botao.style.display = ligado ? "none" : ""
  }

  document.addEventListener("click", async (e) => {
    if (!e.target.closest(".js-ativar-alertas")) return
    localStorage.setItem("simpli-alertas", "1")
    if ("Notification" in window && Notification.permission === "default") await Notification.requestPermission()
    bip(2)
    mostrarEstado()
  })

  // O navegador só libera o som depois de um clique na página; qualquer clique destrava.
  document.addEventListener("click", () => { if (audio && audio.state === "suspended") audio.resume() }, { once: true })

  mostrarEstado()
  consultar()
  setInterval(consultar, 15000)
})
