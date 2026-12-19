# frozen_string_literal: true

module Solicitacoes
  # Cancelar sempre com motivo e no histórico; vendedor cancela o próprio pedido enquanto ninguém assumiu.
  class Cancelar
    def self.call(solicitacao, usuario, motivo)
      return ServiceResult.falha('Informe o motivo do cancelamento', solicitacao) if motivo.blank?
      return ServiceResult.falha('Este pedido já foi encerrado', solicitacao) unless solicitacao.aberta?
      unless pode?(solicitacao, usuario)
        return ServiceResult.falha('Só dá para cancelar enquanto ninguém assumiu o pedido', solicitacao)
      end

      ESolicitacao.transaction do
        solicitacao.operacoes.pendentes_de_digitar.update_all(status: 'cancelada', updated_at: Time.current)
        solicitacao.pendencias.abertas.update_all(status: 'cancelada', updated_at: Time.current)
        solicitacao.update!(status: 'cancelada', motivo_cancelamento: motivo, concluida_em: Time.current)
        EHistorico.registrar(solicitacao, usuario, 'cancelou', "#{usuario.primeiro_nome} cancelou: #{motivo}")
      end
      ServiceResult.sucesso(solicitacao)
    end

    def self.pode?(solicitacao, usuario)
      return true if usuario.operador?

      solicitacao.vendedor_id == usuario.id && solicitacao.livre?
    end
  end
end
