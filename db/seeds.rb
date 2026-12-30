# frozen_string_literal: true

puts '=== Iniciando seed logico do SimpliConsig ==='

ADMIN_EMAIL = 'dhiogoandre26@gmail.com'
# Senha inicial do admin: vem de ADMIN_PASSWORD ou é gerada aleatoriamente e
# impressa no fim do seed. O admin troca no primeiro acesso (must_change_password).
ADMIN_PASSWORD = ENV.fetch('ADMIN_PASSWORD') { SecureRandom.alphanumeric(16) }
ADMIN_CPF = '26122004000'
LEGACY_WRONG_ADMIN_EMAIL = 'dhioganre26@gmail.com'

# Todos os estados do Brasil (sigla => nome), para preencher o combo de UF em qualquer form.
BRAZIL_STATES = [
  %w[AC Acre], %w[AL Alagoas], %w[AP Amapa], %w[AM Amazonas], %w[BA Bahia],
  %w[CE Ceara], ['DF', 'Distrito Federal'], ['ES', 'Espirito Santo'], %w[GO Goias],
  %w[MA Maranhao], ['MT', 'Mato Grosso'], ['MS', 'Mato Grosso do Sul'], ['MG', 'Minas Gerais'],
  %w[PA Para], %w[PB Paraiba], %w[PR Parana], %w[PE Pernambuco], %w[PI Piaui],
  ['RJ', 'Rio de Janeiro'], ['RN', 'Rio Grande do Norte'], ['RS', 'Rio Grande do Sul'],
  %w[RO Rondonia], %w[RR Roraima], ['SC', 'Santa Catarina'], ['SP', 'Sao Paulo'],
  %w[SE Sergipe], %w[TO Tocantins]
].freeze

def upsert_record(klass, find_by, attributes = {})
  record = klass.find_or_initialize_by(find_by)
  record.assign_attributes(attributes)
  record.save! if record.new_record? || record.changed?
  record
end

def catalog_record(klass, descricao, codigo: nil)
  record = if codigo.present? && klass.column_names.include?('codigo')
             klass.find_or_initialize_by(codigo: codigo)
           else
             klass.where('lower(descricao) = ?', descricao.downcase).first_or_initialize
           end

  record.descricao = descricao
  record.codigo = codigo if codigo.present? && record.respond_to?(:codigo=)
  record.save! if record.new_record? || record.changed?
  record
end

def merge_admin_duplicates_into!(admin)
  duplicate_admins = User
                     .where(email: LEGACY_WRONG_ADMIN_EMAIL)
                     .or(User.where(cpf: ADMIN_CPF))
                     .where.not(id: admin.id)

  duplicate_admins.find_each do |duplicate_admin|
    EContrato.where(user_id: duplicate_admin.id).update_all(user_id: admin.id, updated_at: Time.current)
    EMeta.where(user_id: duplicate_admin.id).update_all(user_id: admin.id, updated_at: Time.current)
    duplicate_admin.destroy!
  end
end

ActiveRecord::Base.transaction do
  # Usuarios e acesso
  tipo_admin = catalog_record(GTipoUsuario, 'Admin', codigo: GTipoUsuario::ADMIN)
  catalog_record(GTipoUsuario, 'Gerente', codigo: GTipoUsuario::GERENTE)
  catalog_record(GTipoUsuario, 'Usuario', codigo: GTipoUsuario::USUARIO)

  status_user_ativo = catalog_record(GStatusUser, 'Ativo', codigo: GStatusUser::ATIVO)
  catalog_record(GStatusUser, 'Inativo', codigo: GStatusUser::INATIVO)
  catalog_record(GStatusUser, 'Bloqueado', codigo: GStatusUser::BLOQUEADO)

  # Localizacao: todos os estados do Brasil, para o combo de UF nunca ficar incompleto.
  estados_por_sigla = BRAZIL_STATES.each_with_object({}) do |(sigla, nome), memo|
    memo[sigla] = upsert_record(GEstado, { sigla: sigla }, nome_fantasia: nome)
  end
  estado_ro = estados_por_sigla.fetch('RO')

  # Municipios: todos os do IBGE (db/seed_files/municipios_ibge.csv), para a cidade sempre seguir a UF escolhida.
  Municipios::ImportarIbge.call
  cidade_porto_velho = GCidade.find_by!(codigo_ibge: 1_100_205)

  upsert_record(GBairro, { descricao: 'Centro', g_cidade: cidade_porto_velho })
  upsert_record(GBairro, { descricao: 'Costa e Silva', g_cidade: cidade_porto_velho })

  # Tabelas de dominio usadas como FKs nos cadastros operacionais
  catalog_record(GSexo, 'Masculino')
  catalog_record(GSexo, 'Feminino')
  catalog_record(GSexo, 'Nao informado')

  # Convênios na lista e na ordem do escritório (GOrgao::CATALOGO).
  Convenios::Atualizar.call

  catalog_record(GTipoBeneficio, 'Aposentadoria')
  catalog_record(GTipoBeneficio, 'Pensao por morte')
  catalog_record(GTipoBeneficio, 'BPC/LOAS')
  catalog_record(GTipoBeneficio, 'Auxilio')

  catalog_record(GMargemTipo, 'Margem consignavel')
  catalog_record(GMargemTipo, 'Margem cartao')
  catalog_record(GMargemTipo, 'Cartao beneficio')

  catalog_record(GStatusCliente, 'Ativo')
  catalog_record(GStatusCliente, 'Em atendimento')
  catalog_record(GStatusCliente, 'Inativo')
  catalog_record(GStatusCliente, 'Bloqueado')

  catalog_record(GStatusContrato, 'Pendente')
  catalog_record(GStatusContrato, 'Em analise')
  catalog_record(GStatusContrato, 'Aprovado')
  catalog_record(GStatusContrato, 'Pago')
  catalog_record(GStatusContrato, 'Cancelado')
  catalog_record(GStatusContrato, 'Reprovado')

  # Status de contrato com código, na lista do escritório (GStatusContrato::CATALOGO).
  StatusContrato::Atualizar.call
  # Tipos de operação na lista e na ordem do escritório (GTipoOperacao::CATALOGO).
  TiposOperacao::Atualizar.call

  # Promotoras que pagam a comissão (GPromotora::CATALOGO).
  Promotoras::Atualizar.call
  # Bancos na lista do escritório (GBanco::CATALOGO).
  Bancos::Atualizar.call

  # Empresa base = Aguiar Assessoria Empresarial (correspondente bancario, Porto Velho/RO).
  empresa = upsert_record(
    EEmpresa,
    { cnpj: '19796117000151' },
    nome_fantasia: 'Aguiar Assessoria Empresarial',
    razao_social: 'Mylena P. Aguiar Brilhante LTDA',
    email: 'contato@aguiarassessoria.com.br',
    telefone: '(69) 99999-0000',
    endereco: 'Av. dos Imigrantes, 3463 - Costa e Silva, Porto Velho/RO, CEP 76803-611',
    g_cidade: cidade_porto_velho,
    created_by: ADMIN_EMAIL,
    updated_by: ADMIN_EMAIL
  )

  admin = User.find_by(email: ADMIN_EMAIL) ||
          User.find_by(email: LEGACY_WRONG_ADMIN_EMAIL) ||
          User.find_by(cpf: ADMIN_CPF) ||
          User.new

  merge_admin_duplicates_into!(admin) if admin.persisted?

  admin.email = ADMIN_EMAIL
  admin.assign_attributes(
    nome_completo: 'Dhiogo Administrador',
    cpf: ADMIN_CPF,
    telefone: '(27) 99999-2604',
    g_tipo_usuario: tipo_admin,
    g_status_user: status_user_ativo,
    e_empresa: empresa,
    password: ADMIN_PASSWORD,
    password_confirmation: ADMIN_PASSWORD,
    must_change_password: true
  )
  admin.save!

  puts '--- Seed logico criado/atualizado ---'
  puts "Empresa base: #{empresa.nome_fantasia}"
  puts "Admin: #{admin.email} / #{ADMIN_PASSWORD}"
  puts "Tipos de usuario: #{GTipoUsuario.count}"
  puts "Status de usuario: #{GStatusUser.count}"
  puts "Estados: #{GEstado.count}"
  puts "Municipios: #{GCidade.count}"
  puts "Bancos: #{GBanco.count}"
  puts "Tipos de operacao: #{GTipoOperacao.count}"
end

puts '=== Seed logico do SimpliConsig finalizado com sucesso ==='
