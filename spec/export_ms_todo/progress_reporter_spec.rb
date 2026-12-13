# frozen_string_literal: true

require 'spec_helper'
require 'thor'
require_relative '../../lib/export_ms_todo/progress_reporter'
require_relative '../../lib/export_ms_todo/task'

RSpec.describe ExportMsTodo::ProgressReporter do
  let(:output) { instance_double(Thor, say: nil) }
  let(:reporter) { described_class.new(verbose: false, output: output) }
  let(:verbose_reporter) { described_class.new(verbose: true, output: output) }

  describe '#initialize' do
    it 'initializes with zero counts' do
      expect(reporter.total_tasks_in_ms).to eq(0)
      expect(reporter.exported_count).to eq(0)
      expect(reporter.completed_skipped).to eq(0)
      expect(reporter.failed_count).to eq(0)
    end
  end

  describe '#start_fetching' do
    it 'shows message when lists exist' do
      reporter.start_fetching(3)

      expect(output).to have_received(:say).once
      expect(output).to have_received(:say).with('Fetching tasks...', :green)
    end

    it 'does not show message when no lists' do
      reporter.start_fetching(0)

      expect(output).not_to have_received(:say)
    end
  end

  describe '#fetching_list' do
    context 'in default mode' do
      it 'does not show detailed output' do
        reporter.fetching_list('Work', 1, 3)

        expect(output).not_to have_received(:say)
      end
    end

    context 'in verbose mode' do
      it 'shows list progress' do
        verbose_reporter.fetching_list('Work', 1, 3)

        expect(output).to have_received(:say).once
        expect(output).to have_received(:say).with('  → Work (1/3)')
      end
    end
  end

  describe '#fetched_task' do
    let(:task) { instance_double(ExportMsTodo::Task, title: 'Test task', list_name: 'Work') }

    it 'increments total and exported counts' do
      reporter.fetched_task(task, 'Work')

      expect(reporter.total_tasks_in_ms).to eq(1)
      expect(reporter.exported_count).to eq(1)
    end

    context 'in default mode' do
      it 'does not show task details' do
        reporter.fetched_task(task, 'Work')

        expect(output).not_to have_received(:say)
      end
    end

    context 'in verbose mode' do
      it 'shows task details' do
        verbose_reporter.fetched_task(task, 'Work')

        expect(output).to have_received(:say).once
        expect(output).to have_received(:say).with(/Task: 'Test task'/)
      end
    end
  end

  describe '#skipped_completed_task' do
    let(:task) { instance_double(ExportMsTodo::Task, title: 'Done task', list_name: 'Work') }

    before do
      reporter.fetched_task(task, 'Work') # First count as exported
    end

    it 'adjusts counts correctly' do
      reporter.skipped_completed_task(task)

      expect(reporter.exported_count).to eq(0) # Adjusted down
      expect(reporter.completed_skipped).to eq(1)
    end

    context 'in verbose mode' do
      before do
        verbose_reporter.fetched_task(task, 'Work')
      end

      it 'shows skipped message' do
        verbose_reporter.skipped_completed_task(task)

        expect(output).to have_received(:say).with(/Skipped/, :yellow)
      end
    end
  end

  describe '#failed_task' do
    let(:error) { StandardError.new('Network error') }

    before do
      reporter.fetching_list('Work', 1, 1)
    end

    it 'increments failed count' do
      reporter.failed_task('task-123', error)
      expect(reporter.failed_count).to eq(1)
    end

    context 'in verbose mode' do
      it 'shows error details' do
        verbose_reporter.failed_task('task-123', error)

        expect(output).to have_received(:say).with(/Failed: task-123/, :red)
        expect(output).to have_received(:say).with(/Error: Network error/, :red)
      end
    end
  end

  describe '#print_summary' do
    before do
      reporter.start_export
      sleep 0.01 # Small delay to ensure duration > 0
    end

    it 'prints header' do
      reporter.print_summary

      expect(output).to have_received(:say).with(/━{50}/).twice
      expect(output).to have_received(:say).with('Export Summary')
    end

    it 'shows total tasks' do
      reporter.increment_total_tasks(100)
      reporter.print_summary

      expect(output).to have_received(:say).with(/Total tasks in MS Todo:\s+100/)
    end

    it 'shows exported count' do
      reporter.increment_exported(75)
      reporter.print_summary

      expect(output).to have_received(:say).with(/Exported:\s+75/, :green)
    end

    it 'shows completed skipped when > 0' do
      reporter.increment_completed_skipped(25)
      reporter.print_summary

      expect(output).to have_received(:say).with(/Completed.*skipped.*25/, :yellow)
    end

    it 'shows failed count when > 0' do
      reporter.increment_failed(2)
      reporter.print_summary

      expect(output).to have_received(:say).with(/Failed:\s+2/, :red)
      expect(output).to have_received(:say).with(/2 tasks failed/, :yellow)
    end

    it 'shows duration' do
      reporter.print_summary

      expect(output).to have_received(:say).with(/Duration:/)
    end
  end
end
