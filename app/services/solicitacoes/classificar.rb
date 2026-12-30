# frozen_string_literal: true

module Solicitacoes
  # Classificação comercial opcional; não mexe no status da fila (resposta 10).
  module Classificar
    module_function

    def call(usuario:, solicitacao:, classificacao:, contato: nil)
      return ServiceResult.falha('Só o vendedor do pedido ou a gestão classifica a negociação', solicitacao) unless solicitacao.acompanha?(usuario)

      nova = classificacao.presence
      return ServiceResult.falha('Classificação desconhecida', solicitacao) if nova && !ESolicitacao::CLASSIFICACOES.key?(nova)

      antes = solicitacao.classificacao_nome || 'sem classificação'
      mudou = nova != solicitacao.classificacao
      return ServiceResult.falha('Nada mudou', solicitacao) if !mudou && contato.blank?

      solicitacao.update_columns(classificacao: nova, updated_at: Time.current) if mudou

      EHistorico.registrar(solicitacao, usuario, 'contato', "Contato com o cliente: #{contato.strip} (#{usuario.primeiro_nome})") if contato.present?
      EHistorico.registrar(solicitacao, usuario, 'classificacao', "Classificação: #{antes} → #{solicitacao.classificacao_nome || 'sem classificação'} (#{usuario.primeiro_nome})") if mudou
      ServiceResult.sucesso(solicitacao)
    end
  end
end
