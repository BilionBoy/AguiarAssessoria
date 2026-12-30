# frozen_string_literal: true

module Solicitacoes
  # Simulações encerradas que não viraram digitação, para oferecer de novo (resposta 9).
  module Reativaveis
    module_function

    FORA_POR_PADRAO = %w[fechou_negocio sem_interesse].freeze

    def call(usuario:, filtros: {})
      f = filtros.to_h.symbolize_keys
      base = ESolicitacao.where(e_empresa_id: usuario.e_empresa_id, tipo: ESolicitacao::SIMULACAO, status: %w[respondida cancelada])
                         .where.not(id: ESolicitacao.where.not(origem_id: nil).where.not(status: 'cancelada').select(:origem_id))
      base = base.where(vendedor_id: usuario.id) unless usuario.gestao?
      base = base.where(vendedor_id: f[:vendedor_id]) if usuario.gestao? && f[:vendedor_id].present?
      base = base.where(g_orgao_id: f[:g_orgao_id]) if f[:g_orgao_id].present?
      base = base.where(created_at: data(f[:de]).beginning_of_day..) if data(f[:de])
      base = base.where(created_at: ..data(f[:ate]).end_of_day) if data(f[:ate])
      base = filtrar_classificacao(base, f[:classificacao])
      base.includes(:e_cliente, :g_orgao, :vendedor).order(created_at: :desc, id: :desc)
    end

    # Data do último contato registrado em cada pedido.
    def ultimos_contatos(ids)
      EHistorico.where(registro_type: 'ESolicitacao', registro_id: ids, acao: 'contato').group(:registro_id).maximum(:created_at)
    end

    def filtrar_classificacao(base, valor)
      case valor.presence
      when nil then base.where(classificacao: nil).or(base.where.not(classificacao: FORA_POR_PADRAO))
      when 'todas' then base
      when 'sem' then base.where(classificacao: nil)
      else base.where(classificacao: valor)
      end
    end

    def data(valor)
      Date.iso8601(valor.to_s)
    rescue ArgumentError
      nil
    end
  end
end
