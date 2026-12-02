CREATE TABLE bus_operators ( 

    operator_id      SERIAL PRIMARY KEY, 

    operator_name    VARCHAR(100) NOT NULL, 

    contact_person   VARCHAR(100), 

    contact_number   VARCHAR(20), 

    address          VARCHAR(255), 

    license_number   VARCHAR(50) UNIQUE, 

    date_registered  DATE NOT NULL DEFAULT CURRENT_DATE, 

    status           VARCHAR(20) NOT NULL DEFAULT 'active' 

                     CHECK (status IN ('active','suspended')) 

); 

 

CREATE TABLE terminals ( 

    terminal_id            SERIAL PRIMARY KEY, 

    terminal_name          VARCHAR(100) NOT NULL, 

    address                VARCHAR(255), 

    city                   VARCHAR(100), 

    latitude               DECIMAL(9,6), 

    longitude              DECIMAL(9,6), 

    total_bays             INT CHECK (total_bays >= 0), 

    operating_hours_start  TIME, 

    operating_hours_end    TIME 

); 

 

CREATE TABLE terminal_bays ( 

    bay_id       SERIAL PRIMARY KEY, 

    terminal_id  INT NOT NULL REFERENCES terminals(terminal_id), 

    bay_number   VARCHAR(10) NOT NULL, 

    bay_status   VARCHAR(20) NOT NULL DEFAULT 'available' 

                 CHECK (bay_status IN ('available','occupied','maintenance')), 

    bay_type     VARCHAR(30), 

    UNIQUE (terminal_id, bay_number) 

); 

 

CREATE TABLE users ( 

    user_id        SERIAL PRIMARY KEY, 

    username       VARCHAR(50)  NOT NULL UNIQUE, 

    password_hash  VARCHAR(255) NOT NULL, 

    full_name      VARCHAR(100) NOT NULL, 

    email          VARCHAR(100) UNIQUE, 

    phone_number   VARCHAR(20), 

    role           VARCHAR(30) NOT NULL 

                   CHECK (role IN ('dispatcher','operator_admin','transport_authority','commuter', 'driver')), 

    account_status VARCHAR(10) NOT NULL DEFAULT 'pending' 

                   CHECK (account_status IN ('pending','active','inactive')), 

    terminal_id    INT REFERENCES terminals(terminal_id), 

    created_at     TIMESTAMP NOT NULL DEFAULT NOW(), 

    updated_at     TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

CREATE TABLE drivers ( 

    driver_id       SERIAL PRIMARY KEY, 
        
    user_id  INT UNIQUE REFERENCES users(user_id),

    operator_id     INT NOT NULL REFERENCES bus_operators(operator_id), 

    full_name       VARCHAR(100) NOT NULL, 

    license_number  VARCHAR(50) NOT NULL UNIQUE, 

    contact_number  VARCHAR(20), 

    date_hired      DATE, 

    status          VARCHAR(20) NOT NULL DEFAULT 'active' 

                    CHECK (status IN ('active','inactive','suspended')) 

); 

 

CREATE TABLE buses ( 

    bus_id           SERIAL PRIMARY KEY, 

    operator_id      INT NOT NULL REFERENCES bus_operators(operator_id), 

    plate_number     VARCHAR(15) NOT NULL UNIQUE, 

    bus_type         VARCHAR(20) CHECK (bus_type IN ('aircon','ordinary')), 

    seating_capacity INT CHECK (seating_capacity > 0), 

    gps_device_id    VARCHAR(50) UNIQUE, 

    status           VARCHAR(20) NOT NULL DEFAULT 'active' 

                     CHECK (status IN ('active','maintenance','inactive')), 

    date_registered  DATE NOT NULL DEFAULT CURRENT_DATE 

); 

 

CREATE TABLE routes ( 

    route_id                       SERIAL PRIMARY KEY, 

    route_name                     VARCHAR(100) NOT NULL, 

    origin_terminal_id             INT NOT NULL REFERENCES terminals(terminal_id), 

    destination_terminal_id        INT NOT NULL REFERENCES terminals(terminal_id), 

    distance_km                    DECIMAL(6,2), 

    estimated_travel_time_minutes  INT, 

    description                    VARCHAR(255), 

    travel_type                    VARCHAR(10) NOT NULL DEFAULT 'non_stop' 

                                   CHECK (travel_type IN ('non_stop','one_stop','two_stop')), 

    CHECK (origin_terminal_id <> destination_terminal_id) 

); 

 

CREATE TABLE route_waypoints ( 

    waypoint_id          SERIAL PRIMARY KEY, 

    route_id             INT NOT NULL REFERENCES routes(route_id) ON DELETE CASCADE, 

    waypoint_name        VARCHAR(100) NOT NULL, 

    latitude             DECIMAL(9,6) NOT NULL, 

    longitude            DECIMAL(9,6) NOT NULL, 

    sequence_order       INT NOT NULL, 

    is_bottleneck_prone  BOOLEAN NOT NULL DEFAULT FALSE, 

    is_stop_city         BOOLEAN NOT NULL DEFAULT FALSE, 

    UNIQUE (route_id, sequence_order) 

); 

 

-- ---------- Schedules and trips ---------- 

CREATE TABLE trip_schedules ( 

    schedule_id          SERIAL PRIMARY KEY, 

    route_id             INT NOT NULL REFERENCES routes(route_id), 

    bus_id               INT NOT NULL REFERENCES buses(bus_id), 

    driver_id            INT NOT NULL REFERENCES drivers(driver_id), 

    assigned_bay_id      INT REFERENCES terminal_bays(bay_id), 

    scheduled_departure  TIMESTAMP NOT NULL, 

    scheduled_arrival    TIMESTAMP NOT NULL, 

    recurrence_pattern   VARCHAR(50), 

    status               VARCHAR(20) NOT NULL DEFAULT 'active' 

                         CHECK (status IN ('active','suspended','cancelled')), 

    CHECK (scheduled_arrival > scheduled_departure) 

); 

 

CREATE TABLE trips ( 

    trip_id                SERIAL PRIMARY KEY, 

    schedule_id            INT REFERENCES trip_schedules(schedule_id), 

    bus_id                 INT NOT NULL REFERENCES buses(bus_id), 

    driver_id              INT NOT NULL REFERENCES drivers(driver_id), 

    route_id               INT NOT NULL REFERENCES routes(route_id), 

    assigned_bay_id        INT REFERENCES terminal_bays(bay_id), 

    actual_departure_time  TIMESTAMP, 

    actual_arrival_time    TIMESTAMP, 

    predicted_eta          TIMESTAMP, 

    delay_minutes          INT, 

    trip_status            VARCHAR(20) NOT NULL DEFAULT 'in_transit' 

                           CHECK (trip_status IN ('on_time','delayed','cancelled','in_transit','completed')) 

); 

 

CREATE TABLE gps_telemetry ( 

    telemetry_id     BIGSERIAL PRIMARY KEY, 

    bus_id           INT NOT NULL REFERENCES buses(bus_id), 

    trip_id          INT REFERENCES trips(trip_id), 

    latitude         DECIMAL(9,6) NOT NULL, 

    longitude        DECIMAL(9,6) NOT NULL, 

    speed_kph        DECIMAL(5,2) CHECK (speed_kph >= 0), 

    heading_degrees  DECIMAL(5,2) CHECK (heading_degrees >= 0 AND heading_degrees <= 360), 

    recorded_at      TIMESTAMP NOT NULL 

); 

 

CREATE TABLE trip_events ( 

    event_id     SERIAL PRIMARY KEY, 

    trip_id      INT NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE, 

    event_type   VARCHAR(30) NOT NULL 

                 CHECK (event_type IN ('conductor_pickup','passenger_dropoff','stop_arrival','stop_departure')), 

    latitude     DECIMAL(9,6), 

    longitude    DECIMAL(9,6), 

    recorded_at  TIMESTAMP NOT NULL 

); 

-- ---------- Environment data ---------- 

CREATE TABLE weather_data ( 

    weather_id         SERIAL PRIMARY KEY, 

    location_name      VARCHAR(100), 

    latitude           DECIMAL(9,6), 

    longitude          DECIMAL(9,6), 

    weather_condition  VARCHAR(50), 

    temperature_c      DECIMAL(4,1), 

    precipitation_mm   DECIMAL(5,1) CHECK (precipitation_mm >= 0), 

    wind_speed_kph     DECIMAL(5,1) CHECK (wind_speed_kph >= 0), 

    recorded_at        TIMESTAMP NOT NULL 

); 

 

CREATE TABLE traffic_conditions ( 

    traffic_id        SERIAL PRIMARY KEY, 

    waypoint_id       INT NOT NULL REFERENCES route_waypoints(waypoint_id), 

    congestion_level  VARCHAR(10) NOT NULL 

                      CHECK (congestion_level IN ('low','moderate','heavy','severe')), 

    avg_speed_kph     DECIMAL(5,1) CHECK (avg_speed_kph >= 0), 

    recorded_at       TIMESTAMP NOT NULL 

); 

 

-- ---------- AI prediction and dispatch ---------- 

CREATE TABLE delay_predictions ( 

    prediction_id            SERIAL PRIMARY KEY, 

    trip_id                  INT NOT NULL REFERENCES trips(trip_id), 

    weather_id               INT REFERENCES weather_data(weather_id), 

    traffic_id               INT REFERENCES traffic_conditions(traffic_id), 

    model_version            VARCHAR(30) NOT NULL, 

    predicted_eta            TIMESTAMP NOT NULL, 

    predicted_delay_minutes  INT NOT NULL, 

    confidence_score         DECIMAL(4,3) CHECK (confidence_score >= 0 AND confidence_score <= 1), 

    generated_at             TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

CREATE TABLE dispatch_recommendations ( 

    recommendation_id           SERIAL PRIMARY KEY, 

    schedule_id                 INT NOT NULL REFERENCES trip_schedules(schedule_id), 

    recommended_bay_id          INT REFERENCES terminal_bays(bay_id), 

    recommended_departure_time  TIMESTAMP, 

    reason                      VARCHAR(255), 

    status                      VARCHAR(20) NOT NULL DEFAULT 'pending' 

                                CHECK (status IN ('pending','accepted','rejected')), 

    generated_at                TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

-- ---------- Public information display ---------- 

CREATE TABLE pids_displays ( 

    display_id        SERIAL PRIMARY KEY, 

    terminal_id       INT NOT NULL REFERENCES terminals(terminal_id), 

    display_name      VARCHAR(100) NOT NULL, 

    display_location  VARCHAR(100), 

    status            VARCHAR(20) NOT NULL DEFAULT 'online' 

                      CHECK (status IN ('online','offline','maintenance')) 

); 

 

CREATE TABLE pids_announcements ( 

    announcement_id    SERIAL PRIMARY KEY, 

    display_id         INT NOT NULL REFERENCES pids_displays(display_id), 

    trip_id            INT REFERENCES trips(trip_id), 

    message            VARCHAR(255) NOT NULL, 

    announcement_type  VARCHAR(20) NOT NULL 

                       CHECK (announcement_type IN ('arrival','departure','delay','cancellation')), 

    displayed_at       TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

CREATE TABLE notifications ( 

    notification_id  SERIAL PRIMARY KEY, 

    user_id          INT NOT NULL REFERENCES users(user_id), 

    trip_id          INT REFERENCES trips(trip_id), 

    message          VARCHAR(255) NOT NULL, 

    is_read          BOOLEAN NOT NULL DEFAULT FALSE, 

    sent_at          TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

-- ---------- Analytics and reporting ---------- 

CREATE TABLE driver_performance_metrics ( 

    metric_id         SERIAL PRIMARY KEY, 

    driver_id         INT NOT NULL REFERENCES drivers(driver_id), 

    trip_id           INT NOT NULL REFERENCES trips(trip_id), 

    punctuality_score DECIMAL(5,2), 

    delay_minutes     INT, 

    evaluation_date   DATE NOT NULL 

); 

 

CREATE TABLE delay_hotspots ( 

    hotspot_id         SERIAL PRIMARY KEY, 

    waypoint_id        INT NOT NULL REFERENCES route_waypoints(waypoint_id), 

    avg_delay_minutes  DECIMAL(6,2), 

    incident_count     INT CHECK (incident_count >= 0), 

    period_start       DATE NOT NULL, 

    period_end         DATE NOT NULL, 

    CHECK (period_end >= period_start) 

); 

 

CREATE TABLE performance_reports ( 

    report_id         SERIAL PRIMARY KEY, 

    operator_id       INT REFERENCES bus_operators(operator_id), 

    generated_by      INT NOT NULL REFERENCES users(user_id), 

    report_type       VARCHAR(20) NOT NULL 

                      CHECK (report_type IN ('punctuality','hotspot','utilization')), 

    date_range_start  DATE NOT NULL, 

    date_range_end    DATE NOT NULL, 

    file_path         VARCHAR(255), 

    generated_at      TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

-- ---------- Indexes for frequent queries ---------- 

CREATE INDEX idx_telemetry_bus_time   ON gps_telemetry (bus_id, recorded_at); 

CREATE INDEX idx_telemetry_trip       ON gps_telemetry (trip_id); 

CREATE INDEX idx_trips_status         ON trips (trip_status); 

CREATE INDEX idx_predictions_trip     ON delay_predictions (trip_id, generated_at); 

CREATE INDEX idx_notifications_user   ON notifications (user_id, is_read); 

CREATE INDEX idx_traffic_waypoint     ON traffic_conditions (waypoint_id, recorded_at); 

 

-- ---------- Commuter preferences and feedback ---------- 

CREATE TABLE followed_routes ( 

    user_id      INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE, 

    route_id     INT NOT NULL REFERENCES routes(route_id), 

    followed_at  TIMESTAMP NOT NULL DEFAULT NOW(), 

    PRIMARY KEY (user_id, route_id) 

); 

 

CREATE TABLE notification_preferences ( 

    user_id                  INT PRIMARY KEY REFERENCES users(user_id) ON DELETE CASCADE, 

    delay_threshold_minutes  INT NOT NULL DEFAULT 10 CHECK (delay_threshold_minutes >= 0), 

    via_sms                  BOOLEAN NOT NULL DEFAULT TRUE, 

    via_push                 BOOLEAN NOT NULL DEFAULT TRUE 

); 

 

CREATE TABLE user_feedback ( 

    feedback_id    SERIAL PRIMARY KEY, 

    user_id        INT NOT NULL REFERENCES users(user_id), 

    trip_id        INT REFERENCES trips(trip_id), 

    feedback_type  VARCHAR(20) NOT NULL 

                   CHECK (feedback_type IN ('prediction_rating','issue_report')), 

    rating         INT CHECK (rating BETWEEN 1 AND 5), 

    message        VARCHAR(500), 

    submitted_at   TIMESTAMP NOT NULL DEFAULT NOW() 

); 

 

CREATE INDEX idx_feedback_trip ON user_feedback (trip_id); 