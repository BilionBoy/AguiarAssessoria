# frozen_string_literal: true

# Lote de CPFs (resposta 12).
module Lotes
  module_function

  # Lote só para convênio que se resolve com CPF, nome e vínculo.
  def aceita?(orgao)
    regra = Solicitacoes::CamposPorConvenio.para(orgao)
    !(regra[:telefone] || regra[:nascimento] || regra[:bancos] || regra[:observacao_obrigatoria])
  end

  def convenios = GOrgao.na_ordem.select { |o| aceita?(o) }
end
