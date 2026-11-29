#!/usr/bin/ruby
#
# Ship - Simple class to wrap ShipAIS munging
#
# (c) Copyright 2009-2013 MCQN Ltd.

class Ship
  attr_accessor :mmsi, :longitude, :latitude, :url, :name, :details, :destination

  def initialize(mmsi)
    # id - the pcXXX id from the HTML
    @mmsi = mmsi
    @longitude = nil
    @latitude = nil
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
    @ship_type = ""
    # url - URL to see the location of the ship
    @url = ""
    # Details of the ship (usually the type of vessel)
    @details = ""
    # Where it's headed
    @destination = ""
  end

  def update(packet)
    # Make a note of our current state
    previous_state = {}
    instance_variables.each do |v|
      previous_state[v] = instance_variable_get(v)
    end
    if packet.message_type == 5 or packet.message_type == 24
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
    else
      @speed = packet.speed_over_ground if defined?(packet.speed_over_ground)
      @longitude = packet.longitude
      @latitude = packet.latitude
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
    new_state.delete(:@longitude)
    new_state.delete(:@latitude)
    if new_state != previous_state
      instance_variables.each do |v|
        if previous_state[v] != new_state[v]
          puts "    #{v}: #{previous_state[v]} -> #{new_state[v]}"
        end
      end
    end
    puts "#{ship_name} [#{@longitude} #{@latitude}] speed #{@speed}, #{@status} #{@special_manoeuvre} #{@raim}"
  end

  def ship_name
    # Get as much as we can
    if @name and @imo
      "#{@name} (#@imo)"
    elsif @name
      "#{@name}"
    elsif @imo
      "Ship (#{@imo})"
    else
      "Ship #{@mmsi}"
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

