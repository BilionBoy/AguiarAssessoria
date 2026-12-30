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

  // Prévia da comissão do corretor: promotora × repasse, arredondado só no fim (resposta 3).
  const numero = (t) => { const v = String(t || "").replace(/[^\d,.-]/g, ""); if (!v) return null; return parseFloat(v.includes(",") ? v.replace(/\./g, "").replace(",", ".") : v) }
  const reais = (v) => v.toLocaleString("pt-BR", { style: "currency", currency: "BRL" })
  function previaComissao(form) {
    const caixa = form.querySelector(".js-resultado-comissao"); if (!caixa) return
    const prom = numero(form.querySelector(".js-com-promotora")?.value); const rep = numero(form.querySelector(".js-repasse")?.value)
    const lib = numero(form.querySelector("[name='e_contrato[valor_total]']")?.value)
    if (prom === null || rep === null) { caixa.textContent = "Aguardando a comissão da promotora"; return }
    const valor = Math.round((prom * rep / 100 + Number.EPSILON) * 100) / 100
    caixa.textContent = lib > 0 ? `${reais(valor)} · ${(valor / lib * 100).toFixed(2).replace(".", ",")}% do liberado` : reais(valor)
  }
  document.addEventListener("input", (e) => { if (e.target.closest("form") && e.target.matches(".js-com-promotora, .js-repasse, [name='e_contrato[valor_total]']")) previaComissao(e.target.closest("form")) })

  // Totais do fechamento enquanto o financeiro marca comissões e valores a descontar.
  function totaisFechamento(form) {
    let com = 0, cred = 0, desc = 0
    form.querySelectorAll(".js-fech-comissao:checked").forEach((c) => { com += parseFloat(c.dataset.valor) || 0 })
    form.querySelectorAll(".js-fech-mov").forEach((c) => { const v = numero(c.value) || 0; if (c.dataset.sinal === "-1") desc += v; else cred += v })
    const escrever = (sel, v) => { const el = form.querySelector(sel); if (el) el.textContent = reais(v) }
    escrever(".js-tot-com", com); escrever(".js-tot-cred", cred); escrever(".js-tot-desc", desc); escrever(".js-tot-liq", com + cred - desc)
  }
  document.addEventListener("input", (e) => { const f = e.target.closest("form.js-fechamento"); if (f) totaisFechamento(f) })
  document.addEventListener("change", (e) => { const f = e.target.closest("form.js-fechamento"); if (f) totaisFechamento(f) })

  // Pendência do banco: escolher operador só quando é o banco que resolve.
  document.addEventListener("change", (e) => {
    if (!e.target.matches(".js-lado")) return
    const sel = e.target.closest("form").querySelector(".js-resp-banco")
    if (sel) sel.hidden = e.target.value !== "banco"
  })
  // Lote: conta as linhas enquanto cola.
  document.addEventListener("input", (e) => {
    if (!e.target.matches(".js-lote-texto")) return
    const n = e.target.value.split("\n").filter((l) => l.trim()).length
    const c = document.querySelector(".js-lote-contador")
    if (c) c.textContent = n ? `${n} ${n === 1 ? "linha" : "linhas"}` : ""
  })

  // Pensionista do Federal: o instituidor aparece só quando marcado.
  document.addEventListener("change", (e) => {
    if (!e.target.matches(".js-pensionista")) return
    const caixa = e.target.closest(".js-pensao").querySelector(".js-instituidor")
    caixa.hidden = !e.target.checked
    if (e.target.checked) caixa.querySelector("input").focus()
  })

  // Avisa na hora se o arquivo passa de 10 MB, antes de enviar.
  document.addEventListener("change", (e) => {
    const campo = e.target
    if (!campo.matches('input[type="file"]')) return
    const grande = [...campo.files].find((f) => f.size > 10 * 1024 * 1024)
    campo.setCustomValidity(grande ? `${grande.name} tem mais de 10 MB. Tire uma foto menor ou envie em PDF.` : "")
    if (grande) campo.reportValidity()
  })

  // Atalhos do retorno: preenchem data e hora sem abrir o calendário.
  document.addEventListener("click", (e) => {
    const b = e.target.closest(".atalhos-hora button")
    if (!b) return
    const d = new Date(); d.setDate(d.getDate() + Number(b.dataset.dias)); d.setHours(Number(b.dataset.hora), 0, 0, 0)
    const p = (n) => String(n).padStart(2, "0")
    const campo = b.closest("form").querySelector(".js-agendar-hora")
    campo.value = `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(d.getHours())}:00`
    b.closest("form").querySelector("[name=assunto]").focus()
  })
  // Só um painel de ação aberto por vez; clique fora fecha.
  document.addEventListener("click", (e) => {
    document.querySelectorAll("details.acao-inline[open]").forEach((d) => { if (!d.contains(e.target)) d.removeAttribute("open") })
  })
  function esconderAtalhosVencidos() {
    const agora = new Date().getHours()
    document.querySelectorAll('.atalhos-hora button[data-dias="0"]').forEach((b) => { if (agora >= Number(b.dataset.hora)) b.hidden = true })
  }

  // Quadro trocado pelo Turbo (ex.: depois de Assumir/Responder): prepara os campos novos.
  document.addEventListener("turbo:frame-load", (e) => { prepararDinheiro(e.target); prepararRepetiveis(e.target); limitarDatas(e.target); prepararPago(e.target) })

  document.addEventListener("DOMContentLoaded", () => {
    prepararDinheiro(document); prepararRepetiveis(document); limitarDatas(document); prepararPago(document); esconderAtalhosVencidos()
    document.querySelectorAll("form.js-fechamento").forEach(totaisFechamento)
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
