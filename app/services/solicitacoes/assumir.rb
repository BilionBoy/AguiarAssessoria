# frozen_string_literal: true

module Solicitacoes
  # Só um operador fica com o pedido: o UPDATE condicional decide no banco quem chegou primeiro (OP-05, T03).
  class Assumir
    def self.call(solicitacao, usuario)
      agora = Time.current
      tomou = ESolicitacao.where(id: solicitacao.id, status: 'aguardando', operador_id: nil).update_all(
        ["operador_id = ?, status = 'em_atendimento', assumida_em = ?, updated_at = ?, lock_version = lock_version + 1",
         usuario.id, agora, agora]
      )
      solicitacao.reload
      if tomou == 1
        EHistorico.registrar(solicitacao, usuario, 'assumiu', "#{usuario.primeiro_nome} assumiu")
        ServiceResult.sucesso(solicitacao)
      elsif solicitacao.operador
        ServiceResult.falha("#{solicitacao.operador.primeiro_nome} já assumiu este pedido", solicitacao)
      else
        ServiceResult.falha("Este pedido não está mais na fila (#{solicitacao.status_nome})", solicitacao)
      end
    end
  end
end
