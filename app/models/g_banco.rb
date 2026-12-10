# frozen_string_literal: true

class GBanco < ApplicationRecord
  # Lista do escritório: [código COMPE, nome]. Sem código, o banco é achado pelo nome.
  CATALOGO = [
    %w[001 Banco\ do\ Brasil],
    %w[033 Santander],
    %w[104 Caixa\ Economica\ Federal],
    %w[237 Bradesco],
    %w[341 Itau],
    %w[623 Pan],
    %w[626 C6\ Bank],
    %w[041 Banrisul],
    %w[318 BMG],
    %w[422 Safra],
    %w[707 Daycoval],
    %w[389 Mercantil\ do\ Brasil],
    %w[069 Crefisa],
    %w[096 Bonsucesso\ Consignado],
    %w[121 Agibank],
    %w[169 Olé\ Consignado],
    %w[329 Original],
    %w[077 Inter],
    %w[212 Master],
    %w[243 Master\ (Multiplo)],
    %w[935 Facta\ Financeira],
    %w[756 Sicoob],
    %w[748 Sicredi],
    %w[290 PagBank],
    %w[335 Digio],
    [nil, 'Quero Mais +'], [nil, 'Amigoz']
  ].freeze

  scope :na_ordem, -> { order(:nome_fantasia) }
end
