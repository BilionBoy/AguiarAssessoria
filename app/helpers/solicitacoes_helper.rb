# frozen_string_literal: true

module SolicitacoesHelper
  def selo_status(codigo, nome)
    content_tag(:span, nome, class: "selo selo-#{codigo}")
  end

  # "Hoje às 10:00", "Amanhã às 09:00" ou "qua, 07/01 às 10:00".
  def quando_retorno(hora)
    dia = hora.to_date
    prefixo = if dia == Date.current then 'Hoje' elsif dia == Date.current + 1 then 'Amanhã' elsif dia == Date.current - 1 then 'Ontem' else l(hora, format: '%a, %d/%m') end
    "#{prefixo} às #{l(hora, format: '%H:%M')}"
  end

  def selo_classificacao(solicitacao)
    return unless solicitacao.classificacao

    content_tag(:span, solicitacao.classificacao_nome, class: "selo selo-cls-#{solicitacao.classificacao}")
  end

  def selo_contrato(contrato)
    status = contrato.g_status_contrato
    content_tag(:span, status&.descricao || '-', class: "selo selo-#{status&.codigo || 'neutro'}")
  end

  def ha_quanto(momento)
    return '-' if momento.blank?

    minutos = ((Time.current - momento) / 60).floor
    return 'agora' if minutos < 1
    return "há #{minutos} min" if minutos < 60
    return "há #{minutos / 60} h" if minutos < 24 * 60

    "há #{minutos / 1440} dia(s)"
  end

  def nome_curto(cliente)
    cliente.nome_completo.to_s.split.first(3).join(' ')
  end

  # Texto que o vendedor cola no WhatsApp: só o necessário, sem CPF nem dado bancário (Dossiê OP-04).
  def texto_oferta_whatsapp(oferta)
    linhas = ["*Simulação de crédito — #{oferta.e_solicitacao.e_cliente.nome_completo.split.first.capitalize}*"]
    linhas << "Banco: #{oferta.g_banco.nome_fantasia}" if oferta.g_banco
    linhas << "Operação: #{oferta.g_tipo_operacao.descricao}" if oferta.g_tipo_operacao
    linhas << "Valor liberado: #{moeda(oferta.valor_liberado)}" if oferta.valor_liberado
    linhas << "Parcelas: #{oferta.prazo}x de #{moeda(oferta.valor_parcela)}" if oferta.prazo && oferta.valor_parcela
    linhas << oferta.observacao if oferta.observacao.present?
    linhas << ''
    linhas << '_Condições sujeitas a nova consulta._'
    linhas.join("\n")
  end
end
