# frozen_string_literal: true

namespace :tipos_operacao do
  desc 'Deixa os tipos de operação iguais à lista do escritório (idempotente, não mexe em usuários nem senhas)'
  task atualizar: :environment do
    puts TiposOperacao::Atualizar.call.inspect
  end
end
