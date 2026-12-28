# frozen_string_literal: true

class EMeta < ApplicationRecord
  include DataPlausivel

  data_plausivel :referencia
  belongs_to :e_empresa
  belongs_to :user, optional: true
end
