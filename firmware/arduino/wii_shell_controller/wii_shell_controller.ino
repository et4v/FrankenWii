// frankenwii front panel controller
//
// the wii's real power button can't plug into the NUC directly, so the esp32
// sits in the middle and pretends to be a normal PC case button. a short tap
// on the NUC's power header turns it on when it's off, and when it's on it
// sends an ACPI power event that linux turns into a clean shutdown (so the
// wii's settings get saved instead of yanking power).
//
// a second optocoupler reads the NUC's power LED back. i wanted the shell LED
// to show what the NUC is *actually* doing, not just guess from button
// presses, since a press doesn't always mean the state changed.
//
// the GPIO numbers are placeholders until i wire up the real board. check
// PANEL1 pin 1 (top left, tiny "1" on the silkscreen) before hooking anything
// to the NUC, and change the pins here if the wiring needs different ones.
//
// this is the same code as ../../src/main.cpp, copied into the folder and
// file name the arduino IDE insists on. if you change one, change both.

// the shell's power button, momentary, other leg to GND.
// INPUT_PULLUP so the pin idles HIGH and reads LOW while held, which means
// no extra resistor on the breadboard.
static const uint8_t PIN_SHELL_BUTTON = 4;   // INPUT_PULLUP, active LOW

// drives the optocoupler across the NUC's PWRBTN# pins. going through an
// optocoupler instead of wiring straight in means the esp32 and the NUC never
// share a ground or voltage, so a wiring mistake can't fry the motherboard.
// the NUC just sees a contact close.
static const uint8_t PIN_POWER_RELAY = 5;    // OUTPUT, active HIGH

// reads the NUC's power LED through a second optocoupler, HIGH only while the
// board is really on. 34-39 are input-only pins with no internal pulls, which
// is fine for a sense line, the circuit has its own pull-down.
static const uint8_t PIN_POWER_SENSE = 34;   // INPUT, no internal pull on 34-39

// the shell's own status LED, standing in for the blue disc-slot glow
static const uint8_t PIN_STATUS_LED = 25;    // OUTPUT, PWM-capable

// buttons bounce for a few ms when pressed. without this one press can read as
// several, and every extra "press" would toggle the NUC's power again.
static const uint32_t DEBOUNCE_MS = 30;
// long enough for the board to count it as a tap, way short of the ~4s hold
// that forces a hard power-off
static const uint32_t RELAY_PULSE_MS = 200;
// the NUC takes a few seconds to actually change state after a press, so blink
// for a while so it doesn't look like nothing happened
static const uint32_t TRANSITION_BLINK_MS = 5000;

// debounce state
static bool lastButtonReading = HIGH;     // raw reading from the last loop
static uint32_t lastButtonChangeMs = 0;   // when the raw reading last flipped
static bool buttonPressed = false;        // debounced, so a press only fires once

// relay pulse is timed with millis() instead of delay() so the loop keeps
// running during the pulse. with delay() the LED would freeze and button
// presses would get missed.
static bool relayActive = false;
static uint32_t relayStartMs = 0;

// status LED state
static uint32_t transitionUntilMs = 0;    // keep blinking until this time
static bool lastPowerState = false;       // kept for later, nothing reads it yet

static uint32_t lastHeartbeatMs = 0;      // for the once-a-second serial print

// close the power contact and start the timer. updateRelay() lets go later,
// so this returns right away instead of blocking for 200ms.
void pulsePowerRelay() {
  Serial.println("button press detected -> pulsing D5 for 200ms");
  digitalWrite(PIN_POWER_RELAY, HIGH);
  relayActive = true;
  relayStartMs = millis();
  transitionUntilMs = millis() + TRANSITION_BLINK_MS;
}

// let go of the contact once the pulse has run long enough
void updateRelay() {
  if (relayActive && millis() - relayStartMs >= RELAY_PULSE_MS) {
    digitalWrite(PIN_POWER_RELAY, LOW);
    relayActive = false;
  }
}

// any time the raw reading flips, restart the settle timer, and only trust it
// once it's been steady for DEBOUNCE_MS. the press fires on the edge, not
// while held, so holding the button down doesn't keep pulsing the NUC.
void updateButton() {
  bool reading = digitalRead(PIN_SHELL_BUTTON);
  if (reading != lastButtonReading) {
    lastButtonChangeMs = millis();
    lastButtonReading = reading;
  }
  if (millis() - lastButtonChangeMs > DEBOUNCE_MS) {
    bool pressedNow = (reading == LOW);
    if (pressedNow && !buttonPressed) {
      pulsePowerRelay();
    }
    buttonPressed = pressedNow;
  }
}

// solid when the NUC is on, off when it's off, and blinking for a fixed window
// after a press. the blink doesn't stop early when the sense pin changes, it
// just runs out the timer.
void updateStatusLed() {
  bool powerOn = digitalRead(PIN_POWER_SENSE) == HIGH;
  if (powerOn != lastPowerState) {
    lastPowerState = powerOn;
  }

  if (millis() < transitionUntilMs) {
    // 250ms on/off, fast enough to read as "working" and not "on"
    bool blinkOn = (millis() / 250) % 2 == 0;
    digitalWrite(PIN_STATUS_LED, blinkOn ? HIGH : LOW);
  } else {
    digitalWrite(PIN_STATUS_LED, powerOn ? HIGH : LOW);
  }
}

void setup() {
  Serial.begin(115200);
  delay(500);  // otherwise the first print happens before the serial monitor is listening
  Serial.println("wii shell controller booted, watching D4 for button presses");

  pinMode(PIN_SHELL_BUTTON, INPUT_PULLUP);
  pinMode(PIN_POWER_RELAY, OUTPUT);
  pinMode(PIN_POWER_SENSE, INPUT);
  pinMode(PIN_STATUS_LED, OUTPUT);

  // force the relay off right away so the esp32 rebooting can never look like
  // a power button press to the NUC
  digitalWrite(PIN_POWER_RELAY, LOW);
  digitalWrite(PIN_STATUS_LED, LOW);
}

void loop() {
  updateButton();
  updateRelay();
  updateStatusLed();

  // print the raw button pin once a second so i can check the wiring from the
  // serial monitor without pulling out a multimeter
  if (millis() - lastHeartbeatMs > 1000) {
    lastHeartbeatMs = millis();
    Serial.print("heartbeat - D4 raw reading: ");
    Serial.println(digitalRead(PIN_SHELL_BUTTON) == LOW ? "LOW (pressed)" : "HIGH (not pressed)");
  }

  delay(5);  // nothing here needs faster than 5ms, no point spinning the cpu
}
