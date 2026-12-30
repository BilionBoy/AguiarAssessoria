# frozen_string_literal: true

namespace :simpli do
  namespace :homolog do
    desc 'Só na homologação: apaga tudo e recarrega catálogos + dados fictícios'
    task recarregar: :environment do
      abort 'Só roda na homologação (HOMOLOGACAO=1 e banco homolog)' unless Simpli.homologacao?

      ENV['DISABLE_DATABASE_ENVIRONMENT_CHECK'] = '1'
      Rake::Task['db:schema:load'].invoke
      Rake::Task['db:seed'].invoke
      Rake::Task['simpli:demo'].invoke
    end
  end
end
