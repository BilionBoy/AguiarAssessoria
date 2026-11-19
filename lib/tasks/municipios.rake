# frozen_string_literal: true

namespace :municipios do
  desc 'Importa/atualiza os municípios do IBGE (idempotente, não mexe em usuários nem senhas)'
  task importar: :environment do
    puts Municipios::ImportarIbge.call.inspect
  end
end
