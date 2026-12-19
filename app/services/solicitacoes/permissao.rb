# frozen_string_literal: true

module Solicitacoes
  # Quem pode mexer no pedido: o operador que assumiu, ou o admin.
  module Permissao
    module_function

    def atende?(solicitacao, usuario)
      usuario.admin? || (usuario.operador? && solicitacao.operador_id == usuario.id)
    end
  end
end
