#!/usr/bin/ruby
#
# Ship - Simple class to wrap ShipAIS munging
#
# (c) Copyright 2009-2013, 2026 MCQN Ltd.

# Location of Kenny Fields station, used to locate the entrance to the river
KENNY_FIELDS_LAT = 53.412438
KENNY_FIELDS_LONG = -2.955869
MERSEY_TO_LIVERPOOL_BAY_DISTANCE = 7600 #0.103985
LIVERPOOL_BAY_TO_MERSEY_DISTANCE = 7400 #0.096109

def distance_between_points(loc1, loc2)
  rad_per_deg = Math::PI/180  # PI / 180
  rkm = 6371                  # Earth radius in kilometers
  rm = rkm * 1000             # Radius in meters

  dlat_rad = (loc2[0]-loc1[0]) * rad_per_deg  # Delta, converted to rad
  dlon_rad = (loc2[1]-loc1[1]) * rad_per_deg

  lat1_rad, lon1_rad = loc1.map {|i| i * rad_per_deg }
  lat2_rad, lon2_rad = loc2.map {|i| i * rad_per_deg }

  a = Math.sin(dlat_rad/2)**2 + Math.cos(lat1_rad) * Math.cos(lat2_rad) * Math.sin(dlon_rad/2)**2
  c = 2 * Math::atan2(Math::sqrt(a), Math::sqrt(1-a))

  rm * c # Delta in meters
end

class Ship
  attr_accessor :mmsi, :longitude, :latitude, :url, :name, :details, :destination

  def initialize(mmsi)
    # id - the pcXXX id from the HTML
    @mmsi = mmsi
    @longitude = nil
    @latitude = nil
    @location = nil
    @speed = nil
    @status = nil
    @imo_number = nil
    @callsign = nil
    @name = nil
    @ship_cargo_type = nil
    @ship_dimension_to_bow = nil
    @ship_dimension_to_stern = nil
    @ship_dimension_to_port = nil
    @ship_dimension_to_starboard = nil
    @eta = nil
    @static_draught = nil
    @destination = nil
  end

  def update_location(lat, long)
    @latitude = lat
    @longitude = long
    # Distance from Kenny Fields
    distance = distance_between_points([KENNY_FIELDS_LAT, KENNY_FIELDS_LONG], [@latitude, @longitude])
    puts "existing location: #{@location} lat: #{@latitude}, long: #{@longitude}, distance: #{distance}"
    if @location.nil?
      if distance > LIVERPOOL_BAY_TO_MERSEY_DISTANCE
        @location = "Liverpool Bay"
      else
        @location = "Mersey"
      end
    end
    if @location == "Mersey"
      # if it's more than 4.3Nm from Kenny Fields then it's left the river
      if distance > MERSEY_TO_LIVERPOOL_BAY_DISTANCE
        @location = "Liverpool Bay"
      end
    else
      # if it's less than 3.8Nm from Kenny Fields then it's now in the river
      if distance < LIVERPOOL_BAY_TO_MERSEY_DISTANCE
        @location = "Mersey"
      end
    end
  end

  def update(packet)
    # Make a note of our current state
    previous_state = {}
    instance_variables.each do |v|
      previous_state[v] = instance_variable_get(v)
    end
    if packet.message_type == 5
      # It's an info message, so no location details
      @imo_number = packet.imo_number
      @callsign = packet.callsign
      @name = packet.name
      @ship_cargo_type = packet.ship_cargo_type_description
      @ship_dimension_to_bow = packet.dimension_to_bow if defined?(packet.dimension_to_bow)
      @ship_dimension_to_stern = packet.dimension_to_stern if defined?(packet.dimension_to_stern)
      @ship_dimension_to_port = packet.dimension_to_port if defined?(packet.dimension_to_port)
      @ship_dimension_to_starboard = packet.dimension_to_starboard if defined?(packet.dimension_to_starboard)
      @eta = packet.eta
      @static_draught = packet.static_draught
      @destination = packet.destination
      puts "Ship #{@mmsi} => #{@imo_number} | #{@callsign} | #{@name} | #{@ship_cargo_type} | #{@ship_dimension_to_bow} | #{@ship_dimension_to_stern} | #{@ship_dimension_to_port} | #{@ship_dimension_to_starboard} | #{@eta} | #{@static_draught} | #{@destination}"
    elsif packet.message_type == 15
      puts "Ignoring message type 15"
    elsif packet.message_type == 24
      puts "Ignoring message type 24"
    else
      @speed = packet.speed_over_ground if defined?(packet.speed_over_ground)
      update_location(packet.latitude, packet.longitude)
      @status = packet.navigational_status_description
      @special_manoeuvre = packet.special_manoeuvre
      @raim = packet.raim?
    end
    new_state = {}
    instance_variables.each do |v|
      new_state[v] = instance_variable_get(v)
    end
    previous_state.delete(:@longitude)
    previous_state.delete(:@latitude)
    previous_state.delete(:@speed)
    new_state.delete(:@longitude)
    new_state.delete(:@latitude)
    new_state.delete(:@speed)
    events = []
    if new_state != previous_state
      instance_variables.each do |v|
        if previous_state[v] != new_state[v]
          puts "    #{v}: #{previous_state[v]} -> #{new_state[v]}"
          # Ignore first initialisations
          unless previous_state[v].nil?
            if v == :@special_manoeuvre
              if new_state[v] == 0
                events.push("#{ship_type_and_name} has stopped special manoeuvres")
              else
                events.push("#{ship_type_and_name} has started special manoeuvres")
              end
            elsif v == :@status
              events.push("#{ship_type_and_name} changed status from #{previous_state[v].strip} to #{new_state[v].strip}")
            elsif v == :@destination
              events.push("#{ship_type_and_name} changed destination from #{previous_state[v].strip} to #{new_state[v].strip}")
            end
            # We always want to report leaving or entering the river
            if v == :@location
              if new_state[v] == "Mersey"
                events.push("#{ship_type_and_name} has entered the river")
              else
                events.push("#{ship_type_and_name} has left the river")
              end
            end
          end
        end
      end
    end
    puts "#{ship_type_and_name} [#{@longitude} #{@latitude}] speed #{@speed}, #{@status} #{@special_manoeuvre} #{@raim}"
    return events
  end

  def ship_type_and_name
    ship_type = @ship_cargo_type
    if ship_type.nil?
      "Vessel #{ship_name}"
    else
      no_vessel_needed = false
      ["vessel", "tug", "tender", "ship", "craft"].each do |vessel_type|
        if ship_type.downcase.include?(vessel_type)
          no_vessel_needed = true
        end
      end
      unless no_vessel_needed
        "#{ship_type} vessel #{ship_name}"
      else
        "#{ship_type} #{ship_name}"
      end
    end
  end

  def ship_name
    # Get as much as we can
    if @name and @imo
      "#{@name.strip} (#@imo)"
    elsif @name
      "#{@name.strip}"
    elsif @imo
      "(#{@imo})"
    else
      "MMSI #{@mmsi}"
    end
  end

  # Check if this boat is currently in the river, or in the bay
  def in_river?
    # This first line crosses from Fort Perch to the corner of Seaforth
    # Container Terminal and so marks the "mouth" of the Mersey
    gradient = -1.75
    offset = 399
    #puts "#{@x.to_i} * #{offset} + #{gradient} > #{@y.to_i}"
    if ((@x.to_i * gradient)+offset) < @y.to_i
      true
    else
      # Unfortunately the line across the mouth also crosses most of the
      # container terminal. Check that it isn't just berthed there
      seaforth_gradient = 2.06
      seaforth_offset = -215
      if ((@x.to_i * seaforth_gradient)+seaforth_offset) < @y.to_i
        # It's not in Seaforth Container Terminal
	false
      else
        true
      end
    end
  end

end

