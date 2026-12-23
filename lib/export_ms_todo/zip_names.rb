# frozen_string_literal: true

# lib/export_ms_todo/zip_names.rb
require 'zip'

# Mark ZIP entry names as UTF-8. Without this, "Café.csv" is unpacked as "Caf├⌐.csv".
Zip.unicode_names = true
