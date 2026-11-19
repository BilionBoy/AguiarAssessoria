# frozen_string_literal: true

namespace :convenios do
  desc 'Deixa os convênios iguais à lista do escritório (idempotente, não mexe em usuários nem senhas)'
  task atualizar: :environment do
    puts Convenios::Atualizar.call.inspect
  end
end
