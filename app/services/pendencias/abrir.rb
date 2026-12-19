# frozen_string_literal: true

module Pendencias
  # "Solicitar correção": o pedido volta ao vendedor; numa digitação, só a operação afetada para (OP-07).
  class Abrir
    def self.call(solicitacao:, usuario:, motivo:, detalhe: nil, e_operacao_id: nil, e_contrato_id: nil)
      unless Solicitacoes::Permissao.atende?(solicitacao, usuario)
        return ServiceResult.falha('Assuma o pedido antes de pedir correção', solicitacao)
      end
      unless %w[em_atendimento digitada].include?(solicitacao.status)
        return ServiceResult.falha('Este pedido não está em atendimento', solicitacao)
      end

      operacao = solicitacao.operacoes.find_by(id: e_operacao_id) if e_operacao_id.present?
      contrato = EContrato.find_by(id: e_contrato_id, e_cliente_id: solicitacao.e_cliente_id) if e_contrato_id.present?
      pendencia = nil
      ESolicitacao.transaction do
        pendencia = solicitacao.pendencias.create!(motivo: motivo, detalhe: detalhe, e_operacao: operacao,
                                                   e_contrato: contrato || operacao&.e_contrato, solicitada_por: usuario)
        marcar(solicitacao, operacao, pendencia.e_contrato, usuario)
        EHistorico.registrar(solicitacao, usuario, 'pediu_correcao',
                             "#{usuario.primeiro_nome} pediu correção: #{pendencia.motivo_nome}")
      end
      ServiceResult.sucesso(pendencia)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.falha(e.record.errors.full_messages.join('. '), solicitacao)
    end

    def self.marcar(solicitacao, operacao, contrato, usuario)
      if contrato
        status = GStatusContrato.find_by(codigo: 'com_pendencia')
        contrato.update!(g_status_contrato: status, status_atualizado_em: Time.current, status_atualizado_por: usuario) if status
        EHistorico.registrar(contrato, usuario, 'pediu_correcao', 'Correção pedida ao vendedor')
      elsif operacao
        operacao.update!(status: 'com_pendencia')
      elsif solicitacao.aberta?
        solicitacao.update!(status: 'aguardando_correcao')
      end
    end
  end
end
