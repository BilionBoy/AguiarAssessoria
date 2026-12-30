# frozen_string_literal: true

module Solicitacoes
  # Nova simulação a partir de uma parada: mesmo convênio e vínculos, margens em branco para consultar de novo (resposta 9).
  module Reaproveitar
    module_function

    def call(anterior)
      s = ESolicitacao.new(tipo: ESolicitacao::SIMULACAO, g_orgao: anterior.g_orgao, origem: anterior, telefone_consulta: anterior.telefone_consulta)
      anterior.vinculos.each { |v| s.vinculos.build(identificador: v.identificador, especie: v.especie) }
      s.vinculos.build if s.vinculos.empty?
      s.operacoes.build
      s
    end
  end
end
