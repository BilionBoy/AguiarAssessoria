# frozen_string_literal: true

module Solicitacoes
  # Filtros da lista de solicitações: situação, tipo, vendedor e busca por nome, CPF, nº do pedido ou proposta.
  module Busca
    module_function

    def call(escopo, usuario:, situacao:, filtros:)
      escopo = por_situacao(escopo, situacao)
      escopo = escopo.where(tipo: filtros[:tipo]) if ESolicitacao::TIPOS.key?(filtros[:tipo])
      escopo = escopo.where(vendedor_id: filtros[:vendedor_id]) if filtros[:vendedor_id].present? && usuario.operador?
      por_termo(escopo, filtros[:busca].to_s.strip)
    end

    def por_situacao(escopo, situacao)
      case situacao
      when 'abertas' then escopo.abertas
      when 'encerradas' then escopo.where.not(status: ESolicitacao::ABERTOS)
      else escopo
      end
    end

    # "#12" ou "00012" acha o pedido; número de proposta acha o pedido que a digitou; 11 dígitos é CPF.
    def por_termo(escopo, termo)
      return escopo if termo.blank?

      digitos = DocumentoPessoal.digitos(termo)
      return escopo.where(id: digitos.to_i) if termo.match?(/\A#\s*\d+\z/)

      nome = "%#{ESolicitacao.sanitize_sql_like(termo)}%"
      com_proposta = EOperacao.joins(:e_contrato).where('e_contratos.numero_contrato ILIKE ?', nome).select(:e_solicitacao_id)
      if termo.match?(/\A[\d.\-\s]+\z/) && digitos.present?
        cpf = escopo.joins(:e_cliente).where('e_clientes.cpf LIKE ?', "%#{digitos}%").select(:id)
        escopo.where(id: cpf).or(escopo.where(id: com_proposta)).or(escopo.where(id: digitos.to_i))
      else
        por_nome = escopo.joins(:e_cliente).where('e_clientes.nome_completo ILIKE ?', nome).select(:id)
        escopo.where(id: por_nome).or(escopo.where(id: com_proposta))
      end
    end
  end
end
