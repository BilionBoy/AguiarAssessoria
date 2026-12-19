# frozen_string_literal: true

namespace :status_contrato do
  desc 'Deixa os status de contrato iguais à lista do Dossiê OP-09 (idempotente, não muda contrato nenhum)'
  task atualizar: :environment do
    puts StatusContrato::Atualizar.call.inspect
  end
end
