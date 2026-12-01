class PowerUp {
  float x, y;
  // 0 = +10% (Common)
  // 1 = x1.5 (Uncommon)
  // 2 = SPD Speed Boost
  // 3 = Rare FIB (prev + current)
  // 4 = +50% Mega Boost
  // 5 = x2 Double (Rare Gold)
  // 6 = RPD Rapid-Fire Buff (4.5s)
  // 7 = SHD Shield Aura (6s damage immunity + deflection)
  // 8 = ACID Power-Down (-35% shrink + sad panic!)
  // 9 = PHI Golden Ratio (x1.6180339887 - Light Purple)
  int type;
  float bobOffset;

  PowerUp(float x, float y, int type) {
    this.x = x;
    this.y = y;
    this.type = type;
    this.bobOffset = random(TWO_PI);
  }

  boolean isHazard() {
    return type == 8;
  }

  void applyTo(Player target) {
    int now = millis();

    if (type == 0) {
      // +10% (min +1)
      BigInteger bonus = target.number.divide(BigInteger.TEN).max(BigInteger.ONE);
      target.absorb(bonus);
    } else if (type == 1) {
      // x1.5 boost
      BigInteger next = target.number.multiply(BigInteger.valueOf(3)).divide(BigInteger.valueOf(2));
      if (next.compareTo(target.number) <= 0) next = target.number.add(BigInteger.ONE);
      target.setNumber(next);
      target.happyUntil = now + 1500;
    } else if (type == 2) {
      // SPD: 5-second speed boost
      target.speedBoostUntil = now + 5000;
      target.happyUntil = now + 1100;
    } else if (type == 3) {
      // Rare FIB: prevNumber + current number
      BigInteger fibSum = target.prevNumber.add(target.number);
      target.setNumber(fibSum);
      target.happyUntil = now + 2400;
    } else if (type == 4) {
      // +50% Mega Boost (min +3)
      BigInteger bonus = target.number.divide(BigInteger.valueOf(2)).max(BigInteger.valueOf(3));
      target.absorb(bonus);
    } else if (type == 5) {
      // x2 Double (Rare)
      target.setNumber(target.number.multiply(BigInteger.valueOf(2)));
      target.happyUntil = now + 2000;
    } else if (type == 6) {
      // RPD: 4.5s Rapid-Fire
      target.rapidFireUntil = now + 4500;
      target.angryUntil = now + 4500;
    } else if (type == 7) {
      // SHD: 6s Protective Deflecting Shield
      target.shieldUntil = now + 6000;
      target.happyUntil = now + 1500;
    } else if (type == 8) {
      // ACID Power-Down: corrodes 35% of your BigInteger
      BigInteger corroded = target.number.multiply(BigInteger.valueOf(65)).divide(BigInteger.valueOf(100)).max(BigInteger.ONE);
      if (corroded.compareTo(target.number) >= 0 && target.number.compareTo(BigInteger.ONE) > 0) {
        corroded = target.number.subtract(BigInteger.ONE);
      }
      target.setNumber(corroded);
      target.lastHitTime = now;
      target.acidHurtUntil = now + 2200;
      target.happyUntil = 0;

      if (target instanceof Bot) {
        Bot b = (Bot)target;
        b.speechText = random(1) < 0.5 ? "ew acid!!" : "ow my digits";
        b.speechUntil = now + 2000;
        b.lastSpokenState = "scared";
      }
    } else if (type == 9) {
      // PHI: Multiplies by the Golden Ratio (1.6180339887) using exact BigInteger arithmetic!
      BigInteger goldenNext = target.number
        .multiply(BigInteger.valueOf(16180339887L))
        .divide(BigInteger.valueOf(10000000000L));
      if (goldenNext.compareTo(target.number) <= 0) {
        goldenNext = target.number.add(BigInteger.ONE);
      }
      target.setNumber(goldenNext);
      target.happyUntil = now + 1900;
    } else if (type == 10) {
      // PI: Balanced x1.314159 boost + 5 seconds of 360-degree circle shooting!
      BigInteger piNext = target.number
        .multiply(BigInteger.valueOf(1314159L))
        .divide(BigInteger.valueOf(1000000L));
      if (piNext.compareTo(target.number) <= 0) {
        piNext = target.number.add(BigInteger.ONE);
      }
      target.setNumber(piNext);
      target.piBuffUntil = now + 5000;
      target.angryUntil = now + 1500;
    } else if (type == 11) {
      // GIFT: Holiday present! Grants +35% growth + 4s Speed + 4s Shield!
      BigInteger giftBonus = target.number.multiply(BigInteger.valueOf(35)).divide(BigInteger.valueOf(100)).max(BigInteger.valueOf(2));
      target.absorb(giftBonus);
      target.speedBoostUntil = now + 4000;
      target.shieldUntil = now + 4000;
      target.happyUntil = now + 2200;
    } else if (type == 12) {
      // CANDY (Trick-or-Treat!): 75% sweet +40% & Rapid-Fire treat, 25% spooky -15% trick!
      if (random(1.0) < 0.75) {
        BigInteger treatBonus = target.number.multiply(BigInteger.valueOf(40)).divide(BigInteger.valueOf(100)).max(BigInteger.valueOf(2));
        target.absorb(treatBonus);
        target.rapidFireUntil = now + 4000;
        target.happyUntil = now + 2000;
      } else {
        BigInteger trickShrink = target.number.multiply(BigInteger.valueOf(85)).divide(BigInteger.valueOf(100)).max(BigInteger.ONE);
        target.setNumber(trickShrink);
        target.acidHurtUntil = now + 1400;
      }
    }
  }

  void display() {
    float floatY = y + sin(millis() * 0.005 + bobOffset) * 4;

    stroke(0);
    strokeWeight(2);
    textAlign(CENTER, CENTER);
    textSize(13);

    if (type == 0) {
      fill(100, 235, 120); // Green +10%
      ellipse(x, floatY, 35, 35);
      fill(0);
      text("+10%", x, floatY - 1);
    } else if (type == 1) {
      fill(255, 215, 60);  // Gold x1.5
      ellipse(x, floatY, 36, 36);
      fill(0);
      text("×1.5", x, floatY - 1);
    } else if (type == 2) {
      fill(80, 215, 255);  // Cyan SPD
      ellipse(x, floatY, 35, 35);
      fill(0);
      text("SPD", x, floatY - 1);
    } else if (type == 3) {
      // Rare FIB (Deep Vibrant Purple)
      float pulse = 44 + sin(millis() * 0.01) * 5;
      noFill();
      stroke(185, 90, 255, 150);
      strokeWeight(2.5);
      ellipse(x, floatY, pulse, pulse);

      fill(175, 70, 255);
      stroke(0);
      strokeWeight(2.2);
      ellipse(x, floatY, 40, 40);
      fill(255);
      text("FIB", x, floatY - 1);
    } else if (type == 4) {
      // +50% Teal Orb
      fill(50, 245, 185);
      ellipse(x, floatY, 37, 37);
      fill(0);
      text("+50%", x, floatY - 1);
    } else if (type == 5) {
      // Rare x2 Orange-Gold Orb
      float pulse = 43 + sin(millis() * 0.009) * 4;
      noFill();
      stroke(255, 170, 40, 140);
      strokeWeight(2);
      ellipse(x, floatY, pulse, pulse);

      fill(255, 155, 35);
      stroke(0);
      strokeWeight(2);
      ellipse(x, floatY, 39, 39);
      fill(0);
      text("×2", x, floatY - 1);
    } else if (type == 6) {
      // RPD Rapid-Fire Crimson Orb
      fill(255, 75, 85);
      ellipse(x, floatY, 36, 36);
      fill(255);
      text("RPD", x, floatY - 1);
    } else if (type == 7) {
      // SHD Shield Royal-Blue Orb
      fill(85, 145, 255);
      ellipse(x, floatY, 36, 36);
      fill(255);
      text("SHD", x, floatY - 1);
    } else if (type == 8) {
      // ACID Power-Down
      float wobble = sin(millis() * 0.014 + bobOffset) * 3;
      noStroke();
      fill(155, 255, 20, 65);
      ellipse(x, floatY, 48 + wobble, 44 - wobble);

      fill(140, 245, 15);
      stroke(20, 60, 10);
      strokeWeight(2.2);
      ellipse(x, floatY, 38, 36);

      float b1 = ((millis() * 0.02 + bobOffset * 10) % 14);
      fill(215, 255, 110);
      noStroke();
      ellipse(x - 10, floatY - 6 - b1, 5, 5);
      ellipse(x + 11, floatY - 2 - (b1 * 0.8), 4, 4);

      fill(15, 45, 5);
      text("ACID", x, floatY - 1);
    } else if (type == 9) {
      // PHI Golden Ratio Orb (Light Purple #d8a6ff with subtle golden-lavender shimmer)
      float pulse = 42 + sin(millis() * 0.008 + bobOffset) * 3.5;
      noFill();
      stroke(#e3c2ff, 130);
      strokeWeight(2);
      ellipse(x, floatY, pulse, pulse);

      fill(#d8a6ff); // Light purple fill
      stroke(0);
      strokeWeight(2);
      ellipse(x, floatY, 37, 37);

      fill(35, 10, 55);
      text("PHI", x, floatY - 1);
    } else if (type == 10) {
      // PI Circle-Nova Orb (Coral-Blue ring aesthetic)
      float ringSpin = millis() * 0.004;
      noFill();
      stroke(#4dd2ff, 170);
      strokeWeight(2);
      arc(x, floatY, 44, 44, ringSpin, ringSpin + PI * 1.4);

      fill(#2b7de9); // Deep sky-blue orb
      stroke(0);
      strokeWeight(2);
      ellipse(x, floatY, 37, 37);

      fill(255);
      text("PI", x, floatY - 1);
    } else if (type == 11) {
      // Festive GIFT box
      rectMode(CENTER);
      fill(#d92626);
      stroke(0);
      strokeWeight(2);
      rect(x, floatY, 34, 34, 5);

      // Gold ribbon cross
      noStroke();
      fill(#ffd23f);
      rect(x, floatY, 7, 32);
      rect(x, floatY, 32, 7);
      rectMode(CORNER);

      fill(255);
      textSize(11);
      text("GIFT", x, floatY - 1);
    } else if (type == 12) {
      // Wrapped Halloween Candy
      fill(#ff7518);
      stroke(0);
      strokeWeight(2);
      triangle(x - 14, floatY, x - 24, floatY - 9, x - 24, floatY + 9);
      triangle(x + 14, floatY, x + 24, floatY - 9, x + 24, floatY + 9);
      
      fill(#8a2be2);
      ellipse(x, floatY, 32, 26);
      
      fill(#ffd633);
      textSize(10);
      text("CANDY", x, floatY - 1);
    }
  }
}
