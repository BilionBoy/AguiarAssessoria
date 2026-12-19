# frozen_string_literal: true

module Solicitacoes
  # Operador responde a simulação com texto e ofertas; isso encerra a tarefa dele, não a negociação (OP-04).
  class Responder
    def self.call(solicitacao, usuario, atributos)
      return ServiceResult.falha('Assuma o pedido antes de responder', solicitacao) unless Permissao.atende?(solicitacao, usuario)
      return ServiceResult.falha('Só simulação recebe ofertas', solicitacao) unless solicitacao.simulacao?
      return ServiceResult.falha('Este pedido não está em atendimento', solicitacao) unless solicitacao.status == 'em_atendimento'

      ofertas = Array(atributos[:ofertas]).map { |o| o.to_h.symbolize_keys }.reject { |o| oferta_vazia?(o) }
      if atributos[:resposta].blank? && ofertas.empty?
        return ServiceResult.falha('Escreva a resposta ou informe ao menos uma oferta', solicitacao)
      end

      ESolicitacao.transaction do
        ofertas.each { |o| solicitacao.ofertas.create!(o.merge(autor: usuario)) }
        solicitacao.anexos_resposta.attach(atributos[:anexos_resposta]) if atributos[:anexos_resposta].present?
        solicitacao.update!(resposta: atributos[:resposta], status: 'respondida', concluida_em: Time.current)
        EHistorico.registrar(solicitacao, usuario, 'respondeu',
                             "#{usuario.primeiro_nome} respondeu com #{ofertas.size} oferta(s)")
      end
      ServiceResult.sucesso(solicitacao)
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.falha(e.record.errors.full_messages.join('. '), solicitacao)
    end

    def self.oferta_vazia?(oferta)
      oferta.slice(:g_banco_id, :valor_liberado, :valor_parcela, :prazo, :observacao).values.all?(&:blank?)
    end
  end
end
