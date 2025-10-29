#include <BluetoothSerial.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

BluetoothSerial SerialBT;
LiquidCrystal_I2C lcd(0x27, 16, 2);

const char* kDeviceName = "ESP32-MED";

const int LED_GREEN = 14;
const int LED_YELLOW = 27;
const int LED_RED = 26;

String incomingBuffer;

void setup() {
  Serial.begin(115200);
  if (!SerialBT.begin(kDeviceName)) {
    Serial.println("No se pudo iniciar el Bluetooth");
    while (true) {
      delay(1000);
    }
  }
  Serial.println("Bluetooth iniciado. Esperando datos...");

  lcd.init();
  lcd.backlight();

  pinMode(LED_GREEN, OUTPUT);
  pinMode(LED_YELLOW, OUTPUT);
  pinMode(LED_RED, OUTPUT);
  setLeds(LOW, LOW, LOW);

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Medicamentos IoT");
  lcd.setCursor(0, 1);
  lcd.print("Esperando datos");
}

void loop() {
  while (SerialBT.available()) {
    char incoming = SerialBT.read();
    if (incoming == '\n') {
      processPayload(incomingBuffer);
      incomingBuffer = "";
    } else if (incoming != '\r') {
      incomingBuffer += incoming;
    }
  }
}

void processPayload(String payload) {
  payload.trim();
  if (payload.length() == 0) {
    return;
  }

  Serial.print("Payload recibido: ");
  Serial.println(payload);

  String medicationName;
  int statusCode = 0;

  int separatorIndex = payload.indexOf('|');
  if (separatorIndex > 0) {
    medicationName = payload.substring(0, separatorIndex);
    String codePart = payload.substring(separatorIndex + 1);
    statusCode = codePart.toInt();
  } else {
    statusCode = payload.toInt();
    medicationName = nameFromCode(statusCode);
  }

  if (medicationName.length() == 0) {
    medicationName = "Sin nombre";
  }

  updateOutputs(medicationName, statusCode);
}

void updateOutputs(const String& medicationName, int statusCode) {
  String statusText;

  switch (statusCode) {
    case 1:
      statusText = "Disponible";
      setLeds(HIGH, LOW, LOW);
      break;
    case 2:
      statusText = "Bajo stock";
      setLeds(LOW, HIGH, LOW);
      break;
    case 3:
      statusText = "Agotado";
      setLeds(LOW, LOW, HIGH);
      break;
    default:
      statusText = "Desconocido";
      setLeds(HIGH, HIGH, HIGH);
      break;
  }

  Serial.print("Medicamento: ");
  Serial.print(medicationName);
  Serial.print(" | Estado: ");
  Serial.println(statusText);

  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print(prepareForLcd(medicationName));
  lcd.setCursor(0, 1);
  lcd.print(prepareForLcd(statusText));
}

void setLeds(int greenState, int yellowState, int redState) {
  digitalWrite(LED_GREEN, greenState);
  digitalWrite(LED_YELLOW, yellowState);
  digitalWrite(LED_RED, redState);
}

String nameFromCode(int code) {
  switch (code) {
    case 1:
      return "Acetaminofen";
    case 2:
      return "Ibuprofeno";
    case 3:
      return "Amoxicilina";
    default:
      return "Medicamento";
  }
}

String prepareForLcd(const String& text) {
  if (text.length() <= 16) {
    return text;
  }
  return text.substring(0, 16);
}
