# frozen_string_literal: true

module Simpli
  # Ambiente de teste do SIM: só com HOMOLOGACAO=1 e banco com "homolog" no nome.
  def self.homologacao?
    ENV['HOMOLOGACAO'] == '1' && ActiveRecord::Base.connection_db_config.database.to_s.include?('homolog')
  end
end
