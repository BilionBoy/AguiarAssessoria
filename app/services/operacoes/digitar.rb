# frozen_string_literal: true

module Operacoes
  # Operador informa a proposta digitada no banco: só agora nasce o contrato, em andamento (OP-08, OP-09).
  class Digitar
    def self.call(**) = new(**).call

    def initialize(operacao:, usuario:, dados:)
      @operacao = operacao
      @solicitacao = operacao.e_solicitacao
      @usuario = usuario
      @dados = dados.to_h.symbolize_keys
    end

    def call
      erro = validar
      return ServiceResult.falha(erro, @operacao) if erro

      contrato = nil
      ESolicitacao.transaction do
        travar
        erro = validar
        raise ActiveRecord::Rollback if erro

        contrato = criar_contrato
        @operacao.update!(status: 'digitada', e_contrato: contrato)
        EHistorico.registrar(@solicitacao, @usuario, 'digitou',
                             "#{@usuario.primeiro_nome} digitou a proposta #{contrato.numero_contrato} (#{@operacao.g_banco.nome_fantasia})")
        EHistorico.registrar(contrato, @usuario, 'digitou', "Proposta digitada por #{@usuario.primeiro_nome}")
        concluir_se_terminou
      end
      erro ? ServiceResult.falha(erro, @operacao) : ServiceResult.sucesso(contrato)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.falha(e.record.errors.full_messages.join('. '), @operacao)
    rescue ActiveRecord::StaleObjectError
      ServiceResult.falha('Outra pessoa mexeu neste pedido agora. Confira e tente de novo.', @operacao)
    end

    private

    # Dois cliques ou duas abas ao mesmo tempo: um espera o outro e a conferência é refeita.
    def travar
      @solicitacao.lock!
      @operacao.lock!
      ActiveRecord::Base.connection.execute("SELECT pg_advisory_xact_lock(#{@operacao.g_banco_id.to_i})")
    end

    def validar
      return 'Assuma o pedido antes de digitar' unless Solicitacoes::Permissao.atende?(@solicitacao, @usuario)
      return 'O pedido não está em atendimento' unless @solicitacao.status == 'em_atendimento'
      return 'Esta operação tem correção pendente com o vendedor' if @operacao.status == 'com_pendencia'
      return 'Esta operação já foi digitada' unless @operacao.status == 'aguardando'
      return 'Informe o número da proposta' if @dados[:numero_contrato].blank?

      numero = @dados[:numero_contrato].to_s.strip.downcase
      duplicado = EContrato.where(g_banco_id: @operacao.g_banco_id).where('LOWER(TRIM(numero_contrato)) = ?', numero).exists?
      'Já existe um contrato com essa proposta nesse banco' if duplicado
    end

    def criar_contrato
      EContrato.create!(
        e_empresa_id: @solicitacao.e_empresa_id, e_cliente: @solicitacao.e_cliente, user: @solicitacao.vendedor,
        digitador: @usuario, g_banco: @operacao.g_banco, g_tipo_operacao: @operacao.g_tipo_operacao,
        g_orgao: @operacao.g_orgao || @solicitacao.g_orgao, numero_contrato: @dados[:numero_contrato].strip,
        produto: @operacao.produto, observacao: @operacao.observacao,
        quantidade_parcelas: @dados[:quantidade_parcelas].presence || @operacao.prazo,
        valor_parcela: @dados[:valor_parcela].presence || @operacao.valor_parcela,
        valor_total: @dados[:valor_total].presence || @operacao.valor_liberado,
        valor_comissao: (@dados[:valor_comissao].presence if @usuario.ve_comissao_promotora_efetivo?),
        g_promotora_id: @dados[:g_promotora_id].presence, percentual_repasse: @dados[:percentual_repasse].presence,
        g_status_contrato_id: @dados[:g_status_contrato_id].presence || status_inicial,
        data_pagamento: @dados[:data_pagamento].presence,
        data_cadastro: Date.current, data_digitacao: @dados[:data_digitacao].presence || Date.current,
        status_atualizado_em: Time.current, status_atualizado_por: @usuario,
        capa_proposta: @dados[:capa_proposta].presence
      )
    end

    def status_inicial
      GStatusContrato.find_by(codigo: 'em_analise')&.id
    end

    def concluir_se_terminou
      return unless @solicitacao.operacoes.reload.all?(&:finalizada?)

      @solicitacao.update!(status: 'digitada', concluida_em: Time.current)
    end
  end
end
