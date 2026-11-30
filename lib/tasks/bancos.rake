# frozen_string_literal: true

namespace :bancos do
  desc 'Deixa os bancos iguais à lista do escritório (idempotente, não mexe em usuários nem senhas)'
  task atualizar: :environment do
    puts Bancos::Atualizar.call.inspect
  end
end
