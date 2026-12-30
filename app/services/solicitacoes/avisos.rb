# frozen_string_literal: true

module Solicitacoes
  # O que a tela consulta a cada 15 s: contadores e eventos novos para tocar som e notificar (OP-05).
  class Avisos
    PARA_OPERADOR = %w[abriu corrigiu cancelou].freeze
    PARA_VENDEDOR = %w[respondeu pediu_correcao digitou cancelou].freeze

    def self.call(usuario, desde:, inicio: false) = new(usuario).call(desde, inicio)

    def initialize(usuario)
      @usuario = usuario
      @visiveis = ESolicitacao.visiveis_para(usuario)
    end

    def call(desde, inicio)
      ultimo = EHistorico.where(registro_type: 'ESolicitacao').maximum(:id).to_i
      return { ultimo: ultimo, contadores: contadores, eventos: [], alterados: [] } if inicio

      { ultimo: ultimo, contadores: contadores, eventos: eventos(desde), alterados: alterados(desde) }
    end

    private

    def contadores
      abertas = ESolicitacao.where(e_empresa_id: @usuario.e_empresa_id).abertas
      {
        fila: @usuario.operador? ? abertas.livres.count : 0,
        presenciais: @usuario.operador? ? abertas.livres.where(prioridade: 1).count : 0,
        minhas_tarefas: abertas.where(operador_id: @usuario.id).count,
        banco: EPendenciaBancaria.where(e_empresa_id: @usuario.e_empresa_id, responsavel_id: @usuario.id, status: 'aberta').count,
        retornos: ERetorno.where(e_empresa_id: @usuario.e_empresa_id, responsavel_id: @usuario.id).vencidos.count,
        correcoes: EPendencia.abertas.joins(:e_solicitacao).where(e_solicitacoes: { vendedor_id: @usuario.id }).count
      }
    end

    # Pedidos que outra pessoa mexeu: a tela aberta deles se atualiza sozinha.
    def alterados(desde)
      EHistorico.where(registro_type: 'ESolicitacao', registro_id: @visiveis.select(:id))
                .where('e_historicos.id > ?', desde).where.not(user_id: @usuario.id).distinct.pluck(:registro_id)
    end

    def eventos(desde)
      acoes = @usuario.operador? ? PARA_OPERADOR : PARA_VENDEDOR
      EHistorico.where(registro_type: 'ESolicitacao', registro_id: @visiveis.select(:id), acao: acoes)
                .where('e_historicos.id > ?', desde).where.not(user_id: @usuario.id)
                .order(:id).limit(10).includes(:registro).filter_map { |h| evento(h) }
    end

    def evento(historico)
      solicitacao = historico.registro
      return if @usuario.operador? && historico.acao == 'cancelou' && solicitacao.operador_id != @usuario.id
      return if !@usuario.operador? && solicitacao.vendedor_id != @usuario.id

      {
        id: historico.id, acao: historico.acao, presencial: solicitacao.presencial? && historico.acao == 'abriu',
        som: Expediente::Vigente.aberto?(empresa_id: solicitacao.e_empresa_id, g_orgao_id: solicitacao.g_orgao_id),
        titulo: titulo(historico, solicitacao), texto: historico.descricao,
        url: Rails.application.routes.url_helpers.e_solicitacao_path(solicitacao)
      }
    end

    def titulo(historico, solicitacao)
      nome = solicitacao.e_cliente.nome_completo.split.first(2).join(' ')
      prefixo = solicitacao.presencial? && historico.acao == 'abriu' ? 'CLIENTE PRESENCIAL — ' : ''
      "#{prefixo}#{solicitacao.tipo_nome} ##{solicitacao.numero} · #{nome}"
    end
  end
end
