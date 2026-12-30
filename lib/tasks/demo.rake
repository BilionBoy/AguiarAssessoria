# frozen_string_literal: true

namespace :simpli do
  desc 'Mac/dev e homologação: equipe e pedidos fictícios em todos os estados (nunca na produção)'
  task demo: :environment do
    abort 'Proibido em produção' if Rails.env.production? && !Simpli.homologacao?

    require Rails.root.join('lib/simpli/demo')
    Simpli::Demo.new.call
  end
end
