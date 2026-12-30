# frozen_string_literal: true

module Lotes
  # Diz se a linha está pronta ou o que falta; pedido aberto igual não é duplicado sozinho.
  module Conferir
    module_function

    def call(item)
      return item if item.enviado?

      lote = item.e_lote
      regra = Solicitacoes::CamposPorConvenio.para(lote.g_orgao)
      cliente = ECliente.find_by(cpf: item.cpf)
      item.nome = cliente.nome_completo if cliente && item.nome.blank?
      aberto = cliente && ESolicitacao.abertas.where(e_empresa_id: lote.e_empresa_id, e_cliente: cliente, g_orgao_id: lote.g_orgao_id).first
      status, mensagem =
        if !DocumentoPessoal.cpf_valido?(item.cpf) then ['invalido', 'Confira os 11 números']
        elsif aberto then ['ja_aberto', "Pedido ##{aberto.numero} em aberto (#{aberto.vendedor.primeiro_nome})"]
        elsif cliente.nil? && item.nome.blank? then ['falta_dado', 'Cliente novo: informe o nome']
        elsif regra[:obrigatorio] && item.identificador.blank? then ['falta_dado', "Informe #{regra[:vinculo]}"]
        elsif regra[:especie] && item.especie.blank? then ['falta_dado', 'Informe a espécie do benefício']
        else ['pronto', nil]
        end
      item.assign_attributes(status: status, mensagem: mensagem)
      item
    end
  end
end
