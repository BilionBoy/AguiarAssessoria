# frozen_string_literal: true

module Solicitacoes
  # Operador devolve o pedido à fila; ele volta no mesmo lugar da ordem de chegada.
  class Devolver
    def self.call(solicitacao, usuario)
      return ServiceResult.falha('Só quem assumiu pode devolver', solicitacao) unless Permissao.atende?(solicitacao, usuario)
      return ServiceResult.falha('Este pedido não está em atendimento', solicitacao) unless solicitacao.status == 'em_atendimento'

      solicitacao.update!(status: 'aguardando', operador: nil, assumida_em: nil)
      EHistorico.registrar(solicitacao, usuario, 'devolveu', "#{usuario.primeiro_nome} devolveu à fila")
      ServiceResult.sucesso(solicitacao)
    end
  end
end
