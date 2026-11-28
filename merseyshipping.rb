require 'socket'
require 'nmea_plus'
require 'pp'

decoder = NMEAPlus::Decoder.new

u1 = UDPSocket.new
u1.bind("127.0.0.1", 12345)

while 1
  packet = u1.recvfrom(1000)
  #puts packet
  begin
    message = decoder.parse(packet[0])
  rescue Exception => e
    puts "failed to parse, error #{e}"
  end
  #puts message.data_type
  if "AIVDM" == message.data_type
    #puts "message_type: #{message.ais.message_type}"                   # prints 5
    #puts "repeat_indicator: #{message.ais.repeat_indicator}"               # prints 0
    #puts message.ais.source_mmsi                    # prints 603916439
    #puts message.ais.inspect
    a = message.ais
    speed = defined?(a.speed_over_ground) ? a.speed_over_ground : "n/a"
    puts "#{a.source_mmsi} #{a.source_mmsi_info.category_description} [#{a.longitude} #{a.latitude}] speed #{speed}"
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
