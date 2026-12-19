# frozen_string_literal: true

module Pendencias
  # Vendedor corrige ou anexa e devolve o mesmo pedido, que volta para o operador que pediu (OP-07, T04).
  class Responder
    def self.call(pendencia:, usuario:, retorno:, anexos: nil)
      solicitacao = pendencia.e_solicitacao
      return ServiceResult.falha('Esta correção já foi respondida', pendencia) unless pendencia.aberta?
      unless solicitacao.vendedor_id == usuario.id || usuario.admin?
        return ServiceResult.falha('Só o vendedor do pedido responde a correção', pendencia)
      end
      return ServiceResult.falha('Escreva o que foi corrigido ou anexe o documento', pendencia) if retorno.blank? && anexos.blank?

      ESolicitacao.transaction do
        pendencia.anexos.attach(anexos) if anexos.present?
        pendencia.update!(status: 'respondida', retorno: retorno, respondida_por: usuario, respondida_em: Time.current)
        pendencia.e_operacao.update!(status: 'aguardando') if pendencia.e_operacao&.status == 'com_pendencia'
        if solicitacao.status == 'aguardando_correcao' && solicitacao.pendencias.abertas.none?
          solicitacao.update!(status: solicitacao.operador_id ? 'em_atendimento' : 'aguardando')
        end
        EHistorico.registrar(solicitacao, usuario, 'corrigiu', "#{usuario.primeiro_nome} enviou a correção")
        EHistorico.registrar(pendencia.e_contrato, usuario, 'corrigiu', 'Vendedor enviou a correção') if pendencia.e_contrato
      end
      ServiceResult.sucesso(pendencia)
    end
  end
end
