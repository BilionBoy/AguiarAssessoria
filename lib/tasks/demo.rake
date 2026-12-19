# frozen_string_literal: true

namespace :simpli do
  desc 'Só no Mac/dev: equipe e pedidos fictícios em todos os estados da central (nunca em produção)'
  task demo: :environment do
    abort 'Proibido em produção' if Rails.env.production?

    require Rails.root.join('lib/simpli/demo')
    Simpli::Demo.new.call
  end
end
