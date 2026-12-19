# frozen_string_literal: true

# Matrícula ou benefício consultado na simulação, com as três margens (vazio é diferente de zero).
class ESolicitacaoVinculo < ApplicationRecord
  include ValorMonetario

  belongs_to :e_solicitacao, inverse_of: :vinculos

  valor_monetario :margem_disponivel, :margem_cartao, :margem_beneficio
end
