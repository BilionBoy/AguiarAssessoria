// Turbo só onde a tela pede (frames da central); as telas antigas seguem com recarga normal.
import { Turbo } from "@hotwired/turbo-rails"
import "controllers"

Turbo.config.drive.enabled = false

// Se a resposta não tem o quadro (ex.: foi para outra tela), abre a página inteira.
document.addEventListener("turbo:frame-missing", (e) => {
  e.preventDefault()
  window.location = e.detail.response.url
})
