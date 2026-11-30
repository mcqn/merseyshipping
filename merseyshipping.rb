require 'socket'
require 'nmea_plus'
require './ship'
require './mastodon'
require 'pp'

u1 = UDPSocket.new
u1.bind("127.0.0.1", 12345)

ships = {}
coastal_stations = {
  2320813 => "Mostyn",
  2320834 => "Seaforth",
  2320772 => "Crosby",
  2320822 => "Trelawnyd"
}

MASTODON_SITE = ENV['MASTODON_SITE']
MASTODON_BEARER_TOKEN = ENV['MASTODON_BEARER_TOKEN']

mastodon = Mastodon.new(MASTODON_SITE, MASTODON_BEARER_TOKEN)

decoder = NMEAPlus::SourceDecoder.new(u1)
decoder.each_complete_message do |message|
  #puts message.data_type
  if "AIVDM" == message.data_type
    #puts "message_type: #{message.ais.message_type}"                   # prints 5
    #puts "repeat_indicator: #{message.ais.repeat_indicator}"               # prints 0
    #puts message.ais.source_mmsi                    # prints 603916439
    #puts message.inspect
    #puts message.ais.inspect
    a = message.ais
    if a.source_mmsi_info.category_description == "Individual ship"
      unless ships.include?(a.source_mmsi)
        puts "### AHOY!  New ship #{a.source_mmsi} spotted"
        ships[a.source_mmsi] = Ship.new(a.source_mmsi)
      end
      events = ships[a.source_mmsi].update(a)
      events.each do |event|
        mastodon.toot(event)
      end
    elsif a.source_mmsi_info.category_description == "Coast station"
      puts "==> Coast station #{coastal_stations[a.source_mmsi]} [#{a.longitude}, #{a.latitude}] epfd_type: #{a.epfd_type} raim? #{a.raim?}"
    else
      puts "###### Unexpected MMSI type #{a.source_mmsi_info.category_description}"
      puts a.source_mmsi_info.inspect
      puts a.inspect
    end
    #puts message.ais.ais_version unless message.ais.ais_version.nil?                    # prints 0
    #puts message.ais.imo_number unless message.ais.imo_number.nil?                     # prints 439303422
    #puts message.ais.callsign.strip unless message.ais.callsign.nil?                 # prints "ZA83R"
    #puts message.ais.name.strip unless message.ais.name.nil?                     # prints "ARCO AVON"
    #puts message.ais.ship_cargo_type unless message.ais.ship_cargo_type.nil?                # prints 69
    #puts message.ais.ship_cargo_type_description unless message.ais.ais_version.nil?    # prints "Passenger, No additional information"
    #puts message.ais.ship_dimension_to_bow unless message.ais.ais_version.nil?          # prints 113
    #puts message.ais.ship_dimension_to_stern unless message.ais.ais_version.nil?        # prints 31
    #puts message.ais.ship_dimension_to_port unless message.ais.ais_version.nil?         # prints 17
    #puts message.ais.ship_dimension_to_starboard unless message.ais.ais_version.nil?    # prints 11
    #puts message.ais.epfd_type unless message.ais.ais_version.nil?                      # prints 0
    #puts message.ais.eta unless message.ais.ais_version.nil?                            # prints <this year>-03-23 19:45:00 <your local time zone offset>
    #puts message.ais.static_draught unless message.ais.ais_version.nil?                 # prints 13.2
    #puts message.ais.destination.strip unless message.ais.ais_version.nil?              # prints "HOUSTON"
    #puts message.ais.dte?                           # prints false
  else
    puts "### Alt message type: #{message.data_type}"
  end
end
