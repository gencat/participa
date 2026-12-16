# frozen_string_literal: true

module PdfSecurity
  class Policy
    class LimitExceeded < StandardError
      attr_reader :reason

      def initialize(reason)
        @reason = reason
        super(reason.to_s)
      end
    end

    MAX_HEADER_BYTES = 1024

    def initialize(path, limits)
      @path = path
      @limits = limits.transform_keys(&:to_sym)
      @reasons = []
    end

    def inspect
      return result(:uninspectable, :too_large) if File.size(@path) > limit(:max_bytes)
      return result(:uninspectable, :malformed) unless valid_header?

      @document = open_document
      return result(:uninspectable, :encrypted) if @document.encrypted?
      return result(:uninspectable, :too_many_revisions) if @document.revisions.count > limit(:max_revisions)
      return result(:uninspectable, :too_many_pages) if @document.pages.count > limit(:max_pages)

      inspect_objects
      @reasons.uniq!
      result(@reasons.empty? ? :clean : :prohibited, *@reasons)
    rescue LimitExceeded => e
      result(:uninspectable, e.reason)
    rescue HexaPDF::Error, IOError, Zlib::Error
      result(:uninspectable, :malformed)
    rescue StandardError
      result(:uninspectable, :internal_error)
    ensure
      @input&.close
    end

    private

    def result(status, *reasons)
      {
        status: status.to_s,
        reasons: reasons.map(&:to_s),
        signed: @document ? @document.signed? == true : false
      }
    end

    def limit(name)
      @limits.fetch(name)
    end

    def validate_stream_size(stream)
      return unless [:ObjStm, :XRef].include?(stream[:Type])

      decoder = stream.stream_decoder
      decoded_bytes = 0
      loop do
        chunk = decoder.resume
        break if chunk.nil?

        decoded_bytes += chunk.bytesize
        raise LimitExceeded, :stream_too_large if decoded_bytes > limit(:max_stream_bytes)
      end
    end

    def valid_header?
      File.open(@path, "rb") { |file| file.read(MAX_HEADER_BYTES).to_s.include?("%PDF-") }
    end

    def open_document
      @input = File.open(@path, "rb")
      HexaPDF::Document.new(
        io: @input,
        config: {
          "parser.on_correctable_error" => ->(*) { false },
          "parser.try_xref_reconstruction" => true,
          "document.auto_decrypt" => false
        }
      )
    end

    # Every indirect object of every revision is visited, so only direct values need to be walked;
    # references are not followed and dangling ones cannot abort the inspection.
    def inspect_objects
      object_count = 0
      @document.revisions.each do |revision|
        objects = {}
        revision.each(only_loaded: false) do |object|
          object_count += 1
          raise LimitExceeded, :too_many_objects if object_count > limit(:max_objects)

          objects[[object.oid, object.gen]] = object
        end
        objects.each_value do |object|
          validate_stream_size(object) if object.is_a?(HexaPDF::Stream)
          inspect_value(object.value, objects)
        end
      end
    end

    def inspect_value(value, objects)
      pending = [value]
      until pending.empty?
        entry = pending.pop
        if entry.is_a?(Hash)
          inspect_dictionary(entry, objects)
          pending.concat(entry.values)
        elsif entry.is_a?(Array)
          pending.concat(entry)
        end
      end
    end

    def inspect_dictionary(dictionary, objects)
      add_reason(:javascript) if dictionary.has_key?(:JS) || dictionary.has_key?(:JavaScript)
      action = resolve(dictionary[:S], objects)
      add_reason(:javascript) if action == :JavaScript
      add_reason(:javascript) if action == :URI && javascript_uri?(resolve(dictionary[:URI], objects))
      add_reason(:xfa) if dictionary.has_key?(:XFA)
    end

    def javascript_uri?(uri)
      uri.to_s.gsub(/[\x00-\x20\x7f]/, "").match?(/\Ajavascript:/i)
    end

    def resolve(value, objects)
      value = objects[[value.oid, value.gen]]&.value if value.is_a?(HexaPDF::Reference)
      value.is_a?(HexaPDF::Object) ? value.value : value
    end

    def add_reason(reason)
      @reasons << reason
    end
  end
end
