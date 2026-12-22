# frozen_string_literal: true

require 'spec_helper'
require 'csv'
require 'json'
require 'rack/test'
require 'tmpdir'
require 'export_ms_todo/task'
require_relative '../api/app'
load File.expand_path('../bin/export-ms-todo', __dir__) unless defined?(ExportMsTodo::CLI)

RSpec.describe 'Single-file export' do
  include Rack::Test::Methods

  def app
    ExportMsTodo::API
  end

  def group(list_name, *titles)
    tasks = titles.map do |title|
      ExportMsTodo::Task.new('id' => title, 'title' => title, 'checklistItems' => [],
                             'listName' => list_name, 'listId' => list_name)
    end
    { list: { 'id' => list_name, 'displayName' => list_name }, tasks: tasks }
  end

  let(:grouped_tasks) { [group('Work', 'Review PR'), group('Home', 'Buy milk', 'Call mum')] }

  before do
    repo = instance_double(ExportMsTodo::TaskRepository, fetch_all_tasks: grouped_tasks)
    allow(ExportMsTodo::TaskRepository).to receive(:new).and_return(repo)
  end

  def expect_all_lists_in_csv(content)
    rows = CSV.parse(content)
    expect(rows.count { |row| row.first == 'TYPE' }).to eq(1)
    expect(rows.drop(1).map { |row| row.first(2) }).to eq(
      [%w[section Work], ['task', 'Review PR'], %w[section Home], ['task', 'Buy milk'], ['task', 'Call mum']]
    )
  end

  def expect_all_lists_in_json(content)
    data = JSON.parse(content)
    expect(data['task_count']).to eq(3)
    expect(data['lists'].to_h { |l| [l['list']['displayName'], l['tasks'].map { |t| t['title'] }] })
      .to eq('Work' => ['Review PR'], 'Home' => ['Buy milk', 'Call mum'])
  end

  def cli_export(format)
    Dir.mktmpdir do |dir|
      path = File.join(dir, "out.#{format}")
      expect do
        ExportMsTodo::CLI.start(['export', '--token', 'x', '--single-file', '--format', format, '--output', path])
      end.to output(/Export complete/).to_stdout
      File.read(path)
    end
  end

  it('writes every list to CSV from the CLI') { expect_all_lists_in_csv(cli_export('csv')) }
  it('writes every list to JSON from the CLI') { expect_all_lists_in_json(cli_export('json')) }

  it 'returns every list as CSV from the API' do
    post '/export', token: 'x', single_file: 'true', format: 'csv'
    expect(last_response).to be_ok
    expect_all_lists_in_csv(last_response.body)
  end

  it 'returns every list as JSON from the API' do
    post '/export', token: 'x', single_file: 'true', format: 'json'
    expect(last_response).to be_ok
    expect_all_lists_in_json(last_response.body)
  end
end
