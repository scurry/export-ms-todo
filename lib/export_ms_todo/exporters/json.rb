# frozen_string_literal: true

# lib/export_ms_todo/exporters/json.rb
require 'json'
require_relative '../utils'

module ExportMsTodo
  module Exporters
    class JSON
      def export(grouped_tasks)
        files_by_list = grouped_tasks.map do |group|
          list = group[:list]
          tasks = group[:tasks]

          [{
            filename: Utils.sanitize_filename(list['displayName'], 'json'),
            content: generate_json(list, tasks)
          }]
        end

        Utils.with_unique_filenames(files_by_list)
      end

      # Every list in one JSON document.
      def export_combined(grouped_tasks)
        data = {
          lists: grouped_tasks.map { |group| list_to_hash(group[:list], group[:tasks]) },
          task_count: grouped_tasks.sum { |group| group[:tasks].size },
          exported_at: Time.now.iso8601
        }

        { filename: 'ms-todo-export.json', content: ::JSON.pretty_generate(data) }
      end

      private

      def generate_json(list, tasks)
        ::JSON.pretty_generate(list_to_hash(list, tasks).merge(exported_at: Time.now.iso8601))
      end

      def list_to_hash(list, tasks)
        {
          list: {
            id: list['id'],
            displayName: list['displayName']
          },
          tasks: tasks.map { |task| task_to_hash(task) },
          task_count: tasks.size
        }
      end

      def task_to_hash(task)
        {
          id: task.id,
          title: task.title,
          body: task.body,
          importance: task.importance,
          status: task.status,
          due_date: task.due_date,
          due_timezone: task.due_timezone,
          recurrence: task.recurrence,
          checklist_items: task.checklist_items,
          list_name: task.list_name,
          list_id: task.list_id,
          created_at: task.created_at,
          updated_at: task.updated_at,
          todoist_priority: task.todoist_priority,
          subtask_count: task.subtask_count
        }
      end
    end
  end
end
