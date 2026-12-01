class Player {
  float x, y;
  float speed = 4.8;
  BigInteger number;
  BigInteger prevNumber;
  BigInteger peakValue;
  float lookOffsetX = 0, lookOffsetY = 0;

  int nextBlinkTime;
  int blinkDuration = 140;
  boolean isBlinking = false;

  String emotion = "normal"; // "normal", "happy", "angry", "sweating", "sad"
  int lastHitTime = -5000;
  int happyUntil = 0;
  int angryUntil = 0;
  int speedBoostUntil = 0;
  int rapidFireUntil = 0;
  int shieldUntil = 0;
  int acidHurtUntil = 0;
  int piBuffUntil = 0;

  int aprilSizeUntil = 0;
  float aprilCustomSize = 85;
  int aprilWordDigitsUntil = 0;
  int aprilColorUntil = 0;
  color aprilCustomColor = color(255);
  boolean aprilDiscoMode = false;
  int aprilKeysmashUntil = 0;
  String aprilKeysmashText = "";

  ArrayList<Integer> recentShotTimes = new ArrayList<Integer>();

  Player(float x, float y, BigInteger startNum) {
    this.x = x;
    this.y = y;
    this.number = startNum;
    this.prevNumber = startNum;
    this.peakValue = startNum;
    this.nextBlinkTime = millis() + int(random(1000, 4000));
  }

  float getEffectiveSpeed() {
    return millis() < speedBoostUntil ? speed * 1.55 : speed;
  }

  void setNumber(BigInteger nextNum) {
    if (!nextNum.equals(this.number)) {
      this.prevNumber = this.number;
      this.number = nextNum;
      this.peakValue = this.peakValue.max(this.number);
    }
  }

  void absorb(BigInteger amount) {
    setNumber(number.add(amount));
    happyUntil = millis() + 1400;
  }

  void lookAt(float targetX, float targetY) {
    float angle = atan2(targetY - y, targetX - x);
    float d = dist(x, y, targetX, targetY);
    float lookAmount = min(d * 0.08, 8);
    lookOffsetX = cos(angle) * lookAmount;
    lookOffsetY = sin(angle) * lookAmount;
  }

  void updateBlink() {
    int now = millis();
    if (!isBlinking && now >= nextBlinkTime) {
      isBlinking = true;
    } else if (isBlinking && now >= nextBlinkTime + blinkDuration) {
      isBlinking = false;
      nextBlinkTime = now + int(random(2000, 4500));
    }
  }

  void recordShot() {
    int now = millis();
    recentShotTimes.add(now);
    for (int i = recentShotTimes.size() - 1; i >= 0; i--) {
      if (now - recentShotTimes.get(i) > 1200) {
        recentShotTimes.remove(i);
      }
    }
  }

  boolean isShootingRapidly() {
    int now = millis();
    int count = 0;
    for (int i = recentShotTimes.size() - 1; i >= 0; i--) {
      if (now - recentShotTimes.get(i) <= 1200) {
        count++;
      } else {
        recentShotTimes.remove(i);
      }
    }
    return count >= 3;
  }

  void updateEmotion(Player human, ArrayList<Bot> allBots) {
    int now = millis();
    peakValue = peakValue.max(number);

    // Acid burn overrides with immediate sad/ouch expression!
    if (now < acidHurtUntil) {
      emotion = "sad";
      return;
    }

    if (this instanceof Bot) {
      Bot selfBot = (Bot)this;
      if (selfBot.isApologizing()) {
        emotion = "sad";
        return;
      }
      if (selfBot.isTaunting()) {
        emotion = "happy";
        return;
      }
    }

    boolean heavilyDamaged = peakValue.compareTo(BigInteger.valueOf(3)) >= 0 &&
      number.multiply(BigInteger.valueOf(3)).compareTo(peakValue) <= 0;
    boolean recentlyHurtAndSmall = (now - lastHitTime < 1500) &&
      number.compareTo(BigInteger.valueOf(3)) <= 0;

    boolean veryCloseBigThreat = false;
    boolean nearbyBiggerThreat = false;
    boolean chasingSmallerPrey = false;
    boolean beingOrbitedByTaunter = false;

    BigInteger dangerThreshold = number.multiply(BigInteger.valueOf(2));

    if (human != this) {
      float d = dist(x, y, human.x, human.y);
      if (d < 190 && human.number.compareTo(dangerThreshold) >= 0) veryCloseBigThreat = true;
      else if (d < 360 && human.number.compareTo(number) > 0) nearbyBiggerThreat = true;
      else if (d < 260 && human.number.compareTo(number) < 0) chasingSmallerPrey = true;
    }

    for (Bot b : allBots) {
      if (b == this) continue;
      float d = dist(x, y, b.x, b.y);

      if (d < 220 && b.number.compareTo(number) < 0 && b.isTaunting()) {
        beingOrbitedByTaunter = true;
      }

      if (b.aggro > 0.05) {
        if (d < 190 && b.number.compareTo(dangerThreshold) >= 0) veryCloseBigThreat = true;
        else if (d < 360 && b.number.compareTo(number) > 0) nearbyBiggerThreat = true;
      }

      if (d < 260 && b.number.compareTo(number) < 0) chasingSmallerPrey = true;
    }

    if (heavilyDamaged || recentlyHurtAndSmall || veryCloseBigThreat) {
      emotion = "sad";
    } else if (nearbyBiggerThreat) {
      emotion = "sweating";
    } else if (now < happyUntil) {
      emotion = "happy";
    } else if (now < angryUntil || chasingSmallerPrey || beingOrbitedByTaunter) {
      emotion = "angry";
    } else {
      emotion = "normal";
    }
  }

  void shootToward(float targetX, float targetY) {
    float angle = atan2(targetY - y, targetX - x);
    BigInteger div = millis() < rapidFireUntil ? BigInteger.valueOf(5) : BigInteger.TEN;
    BigInteger shotPower = number.divide(div).max(BigInteger.ONE);

    if (millis() < piBuffUntil) {
      // Fire a 12-bullet 360-degree (2*PI) ring aligned to your aim angle!
      int ringCount = 12;
      for (int k = 0; k < ringCount; k++) {
        float ringAngle = angle + (TWO_PI / ringCount) * k;
        bullets.add(new Bullet(x, y, ringAngle, shotPower, this));
      }
    } else {
      bullets.add(new Bullet(x, y, angle, shotPower, this));
    }

    angryUntil = millis() + 650;
    recordShot();
  }

  void display() {
    int now = millis();

    // Active buff/debuff rings
    noFill();
    if (now < shieldUntil) {
      stroke(85, 155, 255, 190);
      strokeWeight(3.5);
      ellipse(x, y, 102, 102);
    }
    if (now < piBuffUntil) {
      stroke(#2b7de9, 185);
      strokeWeight(2.5);
      ellipse(x, y, 97, 97);
    }
    if (now < speedBoostUntil) {
      stroke(0, 210, 255, 160);
      strokeWeight(3);
      ellipse(x, y, 92, 92);
    }
    if (now < acidHurtUntil) {
      stroke(150, 255, 25, 190);
      strokeWeight(3);
      ellipse(x, y, 88, 88);
    }
    if (now < rapidFireUntil) {
      stroke(255, 70, 80, 175);
      strokeWeight(2.5);
      ellipse(x, y, 84, 84);
    }

    AbbrevResult abbrev = abbreviateBigInt(number);
    String dispStr = abbrev.text;
    color[] charCols = abbrev.colors;

    // April Fools word-digit prank (e.g., "35" -> "3FIVE")
    if (now < aprilWordDigitsUntil) {
      String[] digitWords = {
        "ZERO", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE"
      };
      String newStr = "";
      ArrayList<Integer> newCols = new ArrayList<Integer>();

      for (int i = 0; i < dispStr.length(); i++) {
        char c = dispStr.charAt(i);
        // Deterministically pick which digits spell out so it doesn't flicker wildly every frame
        if (c >= '0' && c <= '9' && ((i + int(x)) % 2 == 0)) {
          String w = digitWords[c - '0'];
          newStr += w;
          for (int k = 0; k < w.length(); k++) {
            newCols.add(charCols[i]); // Every letter in "FIVE" keeps cyan (#00c8dc)!
          }
        } else {
          newStr += c;
          newCols.add(charCols[i]);
        }
      }

      dispStr = newStr;
      charCols = new color[newCols.size()];
      for (int i = 0; i < newCols.size(); i++) {
        charCols[i] = (color)(int)newCols.get(i);
      }
    }

    // April Fools random size & random color overrides
    float activeSize = (now < aprilSizeUntil) ? aprilCustomSize : 85;
    boolean hasCustomColor = now < aprilColorUntil;

    textFont(numberFont);
    textSize(activeSize);
    textAlign(CENTER, CENTER);

    float spacing = 53 * (activeSize / 85.0);
    float totalWidth = (dispStr.length() - 1) * spacing;
    float startX = x - totalWidth / 2;

    for (int i = 0; i < numStrLengthSafe(dispStr); i++) {
      if (hasCustomColor) {
        fill(aprilDiscoMode ? color(random(50, 255), random(50, 255), random(50, 255)) : aprilCustomColor);
      } else {
        fill(charCols[i]);
      }
      text(dispStr.charAt(i), startX + i * spacing, y);
    }

    float eyeCenterX = x + lookOffsetX;
    float eyeCenterY = (y - 12) + lookOffsetY;

    drawEye(eyeCenterX - 11, eyeCenterY, isBlinking, emotion, true);
    drawEye(eyeCenterX + 11, eyeCenterY, isBlinking, emotion, false);

    if (emotion.equals("sweating") || now < acidHurtUntil || (this instanceof Bot && ((Bot)this).isApologizing())) {
      drawSweatDrop(eyeCenterX + 22, eyeCenterY - 6);
    }
  }

  int numStrLengthSafe(String s) {
    return s.length();
  }
}
