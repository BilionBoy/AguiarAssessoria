# config/initializers/inflections.rb

ActiveSupport::Inflector.inflections(:en) do |inflect|
  inflect.irregular 'g_tipo_usuario',    'g_tipo_usuarios'
  inflect.irregular 'g_sexo',            'g_sexos'
  inflect.irregular 'g_cidade',          'g_cidades'
  inflect.irregular 'g_estado',          'g_estados'
  inflect.irregular 'g_bairro',          'g_bairros'
  inflect.irregular 'g_orgao',           'g_orgaos'
  inflect.irregular 'g_margem_tipo',     'g_margem_tipos'
  inflect.irregular 'g_tipo_beneficio',  'g_tipo_beneficios'
  inflect.irregular 'g_tipo_operacao',   'g_tipo_operacoes'
  inflect.irregular 'g_status_cliente',  'g_status_clientes'
  inflect.irregular 'g_status_contrato', 'g_status_contratos'
  inflect.irregular 'g_banco',           'g_bancos'
  inflect.irregular 'g_status_user',     'g_status_users'
  inflect.irregular 'e_empresa',         'e_empresas'
  inflect.irregular 'e_contrato',        'e_contratos'
  inflect.irregular 'e_meta',            'e_metas'
  inflect.irregular 'e_solicitacao',     'e_solicitacoes'
  inflect.irregular 'e_operacao',        'e_operacoes'
  inflect.irregular 'e_oferta',          'e_ofertas'
  inflect.irregular 'e_pendencia',       'e_pendencias'
end
