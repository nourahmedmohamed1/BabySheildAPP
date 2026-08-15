#include "DHT.h"
#include <Wire.h> 
#include <LiquidCrystal_I2C.h>


// --- LDR Setup ---
#define LDRPIN A2
#define Blue_LEDS 4
#define yellow_led 5


int DECREASING_LIGHT_TIME = 500;
int DEACREASING_LIGHT_RATE = 5;

int baseline = 0;
int VALUE = 0;

int light=255;
bool hasJaundice = false;
int WAITING_SECS = 2;
bool waiting = false;
bool waiting_before_closing_blue = false;




// --- ECG Setup ---
#define ECGPIN A0
int ecgread =0;
const long  REFRACTORY_MS  = 300;
bool        lastAbove      = false;
long        lastBeatTime   = 0;
int         bpm            = 0;

const long  PRINT_INTERVAL = 7000;
long        lastPrintTime  = 0;

// ── Dynamic Threshold Variables ──
int  sigMin        = 1023;   // tracks rolling minimum
int  sigMax        = 0;      // tracks rolling maximum
int  threshold     = 512;    // starts at midpoint, self-adjusts
const long CALIBRATION_MS = 5000; // learns signal for 5 sec before detecting



// --- Ultra Sound Setup ---
#define  ECHO 9
#define TRIG 10
float dist = 0;
int TIMEOUT =10000; 


// --- DHT11 & Fan Setup ---
#define DHTPIN 2       // Digital pin connected to the DHT sensor
#define DHTTYPE DHT11   // Specifying the sensor type
#define fan 6      // Pin connected to your MOSFET/Fan
#define bulb 7
DHT dht(DHTPIN, DHTTYPE);

// --- LCD Setup ---
LiquidCrystal_I2C lcd(0x27,16,2);


// --- Time Variables Setup ---
unsigned long time1 = 0;
unsigned long time2 = 0;
unsigned long time3 = 0;
unsigned long time4 = 0;
unsigned long time5 = 0;
unsigned long time6 = 0;
unsigned long time7 = 0;




void setup() {
  Serial.begin(9600);

  lcd.init();                     
  lcd.init();
  lcd.backlight();

  pinMode(fan, OUTPUT);
  pinMode(bulb,OUTPUT);
  dht.begin();

  pinMode(ECHO,INPUT);
  pinMode(TRIG, OUTPUT);

  pinMode(Blue_LEDS,OUTPUT);

  baseline = analogRead(LDRPIN);
  analogWrite(yellow_led, light);

}

void loop() {
  // // Timer 2: Read Temp every 2 seconds (2000ms)
    if (millis() - time2 >= 500) {
    time2 = millis();
    readTemp();
  }

  // Timer 1: Read LDR every 1 second (500ms)
  if (millis() - time1 >= 500) {
    time1 = millis();
    readLDR();
  }

  if (hasJaundice){
  wait_then_treat_baby();}

  if ((millis() - time3 >= 20)) {
    time3 = millis();
    ECG();
  }

  if ((millis() - time6 >= 500)) {
    time6 = millis();
    UltraSound();
  }

}





