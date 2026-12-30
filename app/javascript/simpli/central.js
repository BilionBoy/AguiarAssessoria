// Central de solicitações: campos por convênio, blocos repetíveis, dinheiro, copiar e linhas clicáveis.
(function () {
  const formatarReais = (texto) => {
    const digitos = texto.replace(/\D/g, "").replace(/^0+/, "")
    if (!digitos) return ""
    const centavos = digitos.padStart(3, "0")
    const inteiro = centavos.slice(0, -2).replace(/\B(?=(\d{3})+(?!\d))/g, ".")
    return `R$ ${inteiro},${centavos.slice(-2)}`
  }

  // Margem aceita negativo: "-" no começo é mantido.
  const formatarComSinal = (texto) => {
    const negativo = texto.trim().startsWith("-")
    const valor = formatarReais(texto)
    return valor && negativo ? `-${valor}` : (negativo && !valor ? "-" : valor)
  }

  function prepararDinheiro(raiz) {
    raiz.querySelectorAll(".js-moeda").forEach((c) => {
      if (c.dataset.pronto) return
      c.dataset.pronto = "1"
      if (c.value) c.value = formatarReais(c.value.includes(",") ? c.value : c.value + "00")
      c.addEventListener("input", () => { c.value = formatarReais(c.value) })
    })
    raiz.querySelectorAll(".js-moeda-sinal").forEach((c) => {
      if (c.dataset.pronto) return
      c.dataset.pronto = "1"
      if (c.value) c.value = formatarComSinal(c.value.includes(",") ? c.value : c.value + "00")
      c.addEventListener("input", () => { c.value = formatarComSinal(c.value) })
    })
  }

  function prepararRepetiveis(raiz) {
    raiz.querySelectorAll(".js-remover").forEach((b) => {
      if (b.dataset.pronto) return
      b.dataset.pronto = "1"
      b.addEventListener("click", () => {
        const bloco = b.closest(".bloco-repetivel")
        const destroy = bloco.querySelector(".js-destroy")
        if (destroy) { destroy.value = "1"; bloco.style.display = "none" } else bloco.remove()
      })
    })
  }

  function adicionar(botao, modeloSel, listaSel) {
    const form = botao.closest("form")
    const modelo = form.querySelector(modeloSel)
    const lista = form.querySelector(listaSel)
    const html = modelo.innerHTML.replace(/NOVO/g, String(Date.now()))
    lista.insertAdjacentHTML("beforeend", html)
    const novo = lista.lastElementChild
    prepararDinheiro(novo); prepararRepetiveis(novo)
    aplicarConvenio(form)
  }

  function aplicarConvenio(form) {
    if (!form.classList.contains("js-nova-solicitacao")) return
    const regras = JSON.parse(form.dataset.regras || "{}")
    const convenio = form.querySelector(".js-convenio")
    const tipo = (form.querySelector(".js-tipo:checked") || form.querySelector("[name='e_solicitacao[tipo]']") || {}).value
    const regra = regras[convenio.value] || null
    const simulacao = tipo !== "digitacao"
    form.querySelectorAll(".js-so-simulacao").forEach((e) => { e.style.display = simulacao ? "" : "none" })
    form.querySelectorAll(".js-so-digitacao").forEach((e) => { e.style.display = simulacao ? "none" : "" })
    const semConvenio = form.querySelector(".js-sem-convenio")
    if (semConvenio) semConvenio.style.display = regra ? "none" : ""
    form.querySelectorAll(".js-campo").forEach((e) => {
      const campo = e.dataset.campo
      let mostrar = false
      if (regra) mostrar = campo === "vinculos" ? !!regra.vinculo : !!regra[campo]
      e.style.display = mostrar ? "" : "none"
    })
    if (regra && regra.vinculo) {
      form.querySelectorAll(".js-rotulo-vinculo").forEach((r) => { r.textContent = regra.vinculo + (regra.obrigatorio ? " *" : "") })
    }
  }

  function copiar(texto, botao) {
    const feito = () => { const antes = botao.innerHTML; botao.innerHTML = "✓ copiado"; setTimeout(() => { botao.innerHTML = antes }, 1600) }
    if (navigator.clipboard && window.isSecureContext) navigator.clipboard.writeText(texto).then(feito)
    else {
      const t = document.createElement("textarea"); t.value = texto; document.body.appendChild(t); t.select()
      document.execCommand("copy"); t.remove(); feito()
    }
  }

  // Calendário só oferece anos de 1900 a 2100; o servidor confere de novo (MAN-01).
  function limitarDatas(raiz) {
    raiz.querySelectorAll('input[type="date"]').forEach((c) => {
      if (!c.min) c.min = "1900-01-01"
      if (!c.max) c.max = "2100-12-31"
    })
  }

  // Data de pagamento só com status Pago: some, fica obrigatória e avisa que sai ao salvar (MAN-03).
  function aplicarPago(sel) {
    const form = sel.closest("form"); const campo = form && form.querySelector(".js-data-pago")
    if (!campo) return
    const pago = (sel.dataset.pagoIds || "").split(",").includes(sel.value)
    const aviso = form.querySelector(".js-aviso-pago")
    campo.max = new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10)
    campo.required = pago
    campo.closest(".js-caixa-pago").style.visibility = pago ? "visible" : "hidden"
    if (pago) {
      if (!campo.value && campo.dataset.antes) campo.value = campo.dataset.antes
      if (aviso) aviso.hidden = true
    } else if (campo.value) {
      campo.dataset.antes = campo.value; campo.value = ""
      if (aviso) { aviso.textContent = `A data de pagamento (${campo.dataset.antes.split("-").reverse().join("/")}) sai ao salvar e fica registrada no histórico.`; aviso.hidden = false }
    }
  }
  function prepararPago(raiz) { raiz.querySelectorAll(".js-status-pago").forEach(aplicarPago) }
  document.addEventListener("change", (e) => { if (e.target.matches(".js-status-pago")) aplicarPago(e.target) })

  // Quadro trocado pelo Turbo (ex.: depois de Assumir/Responder): prepara os campos novos.
  document.addEventListener("turbo:frame-load", (e) => { prepararDinheiro(e.target); prepararRepetiveis(e.target); limitarDatas(e.target); prepararPago(e.target) })

  document.addEventListener("DOMContentLoaded", () => {
    prepararDinheiro(document); prepararRepetiveis(document); limitarDatas(document); prepararPago(document)
    document.querySelectorAll("form.js-nova-solicitacao").forEach((form) => {
      aplicarConvenio(form)
      form.addEventListener("change", (e) => {
        if (e.target.matches(".js-convenio, .js-tipo")) aplicarConvenio(form)
      })
    })
    document.addEventListener("click", (e) => {
      const alvo = e.target.closest(".js-add-vinculo, .js-add-operacao, .js-add-oferta, .js-copiar, .js-linha")
      if (!alvo) return
      if (alvo.matches(".js-add-vinculo")) adicionar(alvo, ".js-modelo-vinculo", ".js-lista-vinculos")
      else if (alvo.matches(".js-add-operacao")) adicionar(alvo, ".js-modelo-operacao", ".js-lista-operacoes")
      else if (alvo.matches(".js-add-oferta")) adicionar(alvo, ".js-modelo-oferta", ".js-lista-ofertas")
      else if (alvo.matches(".js-copiar")) copiar(alvo.dataset.texto, alvo)
      else if (alvo.matches(".js-linha") && !e.target.closest("a, button")) window.location = alvo.dataset.href
    })
    const cpf = document.querySelector(".js-cpf")
    if (cpf && !cpf.readOnly) {
      cpf.addEventListener("input", () => {
        const d = cpf.value.replace(/\D/g, "").slice(0, 11)
        cpf.value = d.replace(/(\d{3})(\d)/, "$1.$2").replace(/(\d{3})(\d)/, "$1.$2").replace(/(\d{3})(\d{1,2})$/, "$1-$2")
      })
    }
  })
})()
