class AbbrevResult {
  String text;
  color[] colors;

  AbbrevResult(String text, color[] colors) {
    this.text = text;
    this.colors = colors;
  }
}

// Ones prefixes (1-9) used when building 11+ (-illion index 11 to 39)
String[] onesPrefixes = {
  "", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "N"
};
color[][] onesColors = {
  {}, // 0: None
  { #d6d645 }, // 1: U
  { #27e623 }, // 2: D
  { #939393 }, // 3: T
  { #f35309, #d92e2e }, // 4: Qa
  { #f35309, #53d981 }, // 5: Qi
  { #04f9a3, #f0f0f0 }, // 6: Sx
  { #04f9a3, #ffb3d9 }, // 7: Sp
  { #04b1e5, #f5d01a }, // 8: Oc
  { #ff6600 }               // 9: N
};

// Tens roots (10, 20, 30, 40, 50)
String[] tensRoots = {
  "", "D", "V", "Tg", "Qu", "Qt"
};
color[][] tensColors = {
  {},                       // 0: < 10
  { #27e623 },              // 10: D
  { #030491 },              // 20: V
  { #939393, #d609f3 },     // 30: Tg (T #939393 + g #d609f3)
  { #f35309, #d6d645 },     // 40: Qu (Q #f35309 + u #d6d645)
  { #f35309, #939393 }      // 50: Qt (Q #f35309 + t #939393)
};

// Dynamically builds the suffix text + per-letter color array for any tier
AbbrevResult buildSuffix(int tier) {
  if (tier <= 0) return new AbbrevResult("", new color[0]);
  if (tier == 1) return new AbbrevResult("K", new color[]{ #f74545 });
  if (tier == 2) return new AbbrevResult("M", new color[]{ #980301 });
  if (tier == 3) return new AbbrevResult("B", new color[]{ #0e1329 });
  if (tier == 4) return new AbbrevResult("T", new color[]{ #939393 });
  
  // Standard -illion index (4 = Qa, 10 = D, 20 = V, 30 = Tg, 40 = Qu, 50 = Qt, up to 59 = NQt)
  int illionIndex = min(tier - 1, 59);
  int ones = illionIndex % 10;
  int tens = illionIndex / 10;
  
  String pText = onesPrefixes[ones];
  color[] pCols = onesColors[ones];
  
  String rText = tensRoots[tens];
  color[] rCols = tensColors[tens];
  
  String fullSuf = pText + rText;
  color[] fullCols = new color[fullSuf.length()];
  
  for (int i = 0; i < pCols.length; i++) {
    fullCols[i] = pCols[i];
  }
  for (int j = 0; j < rCols.length; j++) {
    fullCols[pCols.length + j] = rCols[j];
  }
  
  return new AbbrevResult(fullSuf, fullCols);
}

AbbrevResult abbreviateBigInt(BigInteger num) {
  boolean isNeg = num.signum() < 0;
  BigInteger absNum = num.abs();
  String raw = absNum.toString();
  int len = raw.length();

  if (len <= 3) {
    String full = (isNeg ? "-" : "") + raw;
    color[] cols = new color[full.length()];
    for (int i = 0; i < full.length(); i++) {
      char c = full.charAt(i);
      cols[i] = (c == '-') ? color(230) : digitColors[c - '0'];
    }
    return new AbbrevResult(full, cols);
  }

  // Tier 1 = K (10^3), Tier 11 = D (10^33), Tier 12 = UD (10^36), Tier 21 = V (10^63), Tier 40 = NTg (10^120)
  int tier = min((len - 1) / 3, 60);
  int leadDigits = len - tier * 3;

  String wholePart = (isNeg ? "-" : "") + raw.substring(0, leadDigits);
  String decDigits = raw.substring(leadDigits, min(leadDigits + 2, raw.length()));
  String numPart = wholePart + "." + decDigits;

  AbbrevResult suf = buildSuffix(tier);
  String combined = numPart + suf.text;
  color[] cols = new color[combined.length()];

  for (int i = 0; i < numPart.length(); i++) {
    char c = numPart.charAt(i);
    if (c == '-' || c == '.') {
      cols[i] = color(235);
    } else {
      cols[i] = digitColors[c - '0'];
    }
  }

  for (int j = 0; j < suf.colors.length; j++) {
    cols[numPart.length() + j] = suf.colors[j];
  }

  return new AbbrevResult(combined, cols);
}

void drawTitleScreen() {
  // 1. Live animated night-grasslands arena preview in the background
  float viewW = width / CAM_ZOOM;
  float viewH = height / CAM_ZOOM;
  float camX = (ARENA_W - viewW) / 2;
  float camY = (ARENA_H - viewH) / 2;

  pushMatrix();
  scale(CAM_ZOOM);
  translate(-camX, -camY);
  drawArenaGrid();

  for (PowerUp p : powerUps) p.display();
  for (Bullet b : bullets) b.display();
  for (Bot b : bots) b.display();
  popMatrix();

  // Dark translucent night-meadow vignette overlay
  noStroke();
  fill(#07150c, 185);
  rect(0, 0, width, height);

  // 2. Animated colored-digit title logo ("NUMBER BATTLEGROUNDS")
  String titleTop = "1234567890";
  color[] topCols = {
    digitColors[1], digitColors[2], digitColors[3], digitColors[4], digitColors[5],
    digitColors[6], digitColors[7], digitColors[8], digitColors[9], #f74545
  };

  float logoY = height / 2 - 190 + sin(millis() * 0.004) * 5;
  textSize(78);
  textAlign(CENTER, CENTER);
  float logoSpacing = 53;
  float logoStartX = width / 2 - ((titleTop.length() - 1) * logoSpacing) / 2;

  for (int i = 0; i < titleTop.length(); i++) {
    fill(topCols[i]);
    text(titleTop.charAt(i), logoStartX + i * logoSpacing, logoY);
  }

  // Main title subtitle
  fill(235, 250, 240);
  textSize(44);
  text("NUMBER BATTLEGROUNDS", width / 2, logoY + 75);

  fill(150, 210, 170);
  textSize(17);
  text("grow your number  •  survive the night grasslands", width / 2, logoY + 118);

  // 3. Interactive Mascot "1" with blinking countryball eyes following your cursor!
  float mascotX = width / 2;
  float mascotY = height / 2 - 5;
  player.x = mascotX;
  player.y = mascotY;
  player.lookAt(mouseX, mouseY);
  player.updateBlink();

  textSize(92);
  fill(digitColors[1]); // Red 1
  text("1", mascotX, mascotY);

  float eyeCenterX = mascotX + player.lookOffsetX;
  float eyeCenterY = (mascotY - 12) + player.lookOffsetY;
  drawEye(eyeCenterX - 11, eyeCenterY, player.isBlinking, "happy", true);
  drawEye(eyeCenterX + 11, eyeCenterY, player.isBlinking, "happy", false);

  // 4. Play Button
  float btnW = 240;
  float btnH = 62;
  float btnX = width / 2;
  float btnY = height / 2 + 95;
  boolean hovering = abs(mouseX - btnX) <= btnW / 2 && abs(mouseY - btnY) <= btnH / 2;

  rectMode(CENTER);
  fill(hovering ? #268c4b : #196334);
  stroke(hovering ? #6ef59f : #38a861);
  strokeWeight(3);
  rect(btnX, btnY, btnW, btnH, 14);

  fill(255);
  textSize(26);
  text("PLAY", btnX, btnY - 2);
  rectMode(CORNER);

  fill(175, 220, 190);
  textSize(14);
  text("or press SPACE / ENTER", btnX, btnY + 46);

  // 5. Compact Power-Up & Controls Legend at the bottom
  fill(#091a0f, 210);
  stroke(#245c37);
  strokeWeight(1.5);
  rectMode(CENTER);
  rect(width / 2, height - 78, 860, 88, 12);
  rectMode(CORNER);

  textAlign(CENTER, CENTER);
  textSize(14);
  fill(220, 245, 230);
  text("CONTROLS:   WASD / Arrow Keys to Move   |   Left-Click to Shoot   |   ESC for Title Screen", width / 2, height - 98);

  textSize(13);
  fill(170, 225, 190);
  text("ORBS:   +10% / +50% (Add)   •   ×1.5 / ×2 (Multiply)   •   PHI (×1.618)   •   FIB (Prev + Now)   •   SPD / RPD / SHD   •   ACID (-35%!)", width / 2, height - 62);
}

void drawGameOverScreen() {
  // Live arena still running in the background
  float viewW = width / CAM_ZOOM;
  float viewH = height / CAM_ZOOM;
  float camX = (ARENA_W - viewW) / 2;
  float camY = (ARENA_H - viewH) / 2;
  
  pushMatrix();
  scale(CAM_ZOOM);
  translate(-camX, -camY);
  drawArenaGrid();
  for (PowerUp p : powerUps) p.display();
  for (Bullet b : bullets) b.display();
  for (Bot b : bots) b.display();
  popMatrix();
  
  // Dark red-tinted vignette
  noStroke();
  fill(#1a0808, 195);
  rect(0, 0, width, height);
  
  // Defeated "0" mascot with sad countryball eyes & sweat drop
  float mascotX = width / 2;
  float mascotY = height / 2 - 140;
  
  textFont(numberFont);
  textSize(92);
  textAlign(CENTER, CENTER);
  fill(235); // Crisp light-gray 0 so it stands out on the dark overlay
  text("0", mascotX, mascotY);
  
  drawEye(mascotX - 11, mascotY - 12, false, "sad", true);
  drawEye(mascotX + 11, mascotY - 12, false, "sad", false);
  drawSweatDrop(mascotX + 22, mascotY - 18);
  
  // Game Over Heading & Peak Score
  fill(255, 85, 85);
  textSize(52);
  text("OOF! YOU GOT ELIMINATED", width / 2, height / 2 - 55);
  
  String peakStr = abbreviateBigInt(player.peakValue).text;
  fill(230, 245, 235);
  textSize(22);
  text("Peak Number Reached:  " + peakStr + "  (" + player.peakValue.toString() + ")", width / 2, height / 2 + 5);
  
  // Respawn Button
  float btnW = 240;
  float btnH = 62;
  float btnX = width / 2;
  float btnY = height / 2 + 85;
  boolean hovering = abs(mouseX - btnX) <= btnW / 2 && abs(mouseY - btnY) <= btnH / 2;
  
  rectMode(CENTER);
  fill(hovering ? #268c4b : #196334);
  stroke(hovering ? #6ef59f : #38a861);
  strokeWeight(3);
  rect(btnX, btnY, btnW, btnH, 14);
  
  fill(255);
  textSize(24);
  text("RESPAWN", btnX, btnY - 2);
  rectMode(CORNER);
  
  fill(175, 220, 190);
  textSize(14);
  text("ESC for Title Screen", btnX, btnY + 48);
}

void drawSpeechBubble(float x, float y, String msg, String state) {
  textSize(14);
  float padX = 12;
  float boxW = textWidth(msg) + padX * 2;
  float boxH = 26;

  float jx = state.equals("scared") ? random(-1.5, 1.5) : 0;
  float jy = state.equals("scared") ? random(-1.5, 1.5) : sin(millis() * 0.008) * 1.5;

  float bx = x + jx;
  float by = y + jy;

  color borderCol = color(40);
  if (state.equals("taunting")) borderCol = color(255, 190, 30);
  else if (state.equals("hunting")) borderCol = color(235, 65, 65);
  else if (state.equals("scared")) borderCol = color(90, 175, 255);
  else if (state.equals("kind")) borderCol = color(70, 215, 120);
  else if (state.equals("apology")) borderCol = color(255, 160, 210);

  rectMode(CENTER);
  fill(255, 245);
  stroke(borderCol);
  strokeWeight(2);
  rect(bx, by, boxW, boxH, 8);

  noStroke();
  fill(255, 245);
  triangle(bx - 5, by + boxH / 2 - 1, bx + 5, by + boxH / 2 - 1, bx, by + boxH / 2 + 6);

  stroke(borderCol);
  strokeWeight(2);
  line(bx - 5, by + boxH / 2, bx, by + boxH / 2 + 6);
  line(bx + 5, by + boxH / 2, bx, by + boxH / 2 + 6);

  fill(20);
  textAlign(CENTER, CENTER);
  text(msg, bx, by - 1);
  rectMode(CORNER);
}

void drawEye(float x, float y, boolean closed, String emotion, boolean isLeftEye) {
  stroke(0);
  strokeWeight(2.5);

  if (closed) {
    noFill();
    arc(x, y, 14, 8, 0, PI);
  } else if (emotion.equals("happy")) {
    noFill();
    arc(x, y + 3, 14, 14, PI, TWO_PI);
  } else if (emotion.equals("angry")) {
    fill(255);
    float tilt = isLeftEye ? 0.35 : -0.35;
    pushMatrix();
    translate(x, y);
    rotate(tilt);
    arc(0, 0, 14, 18, -0.2, PI + 0.2, CHORD);
    popMatrix();
  } else if (emotion.equals("sad")) {
    fill(255);
    float tilt = isLeftEye ? -0.35 : 0.35;
    pushMatrix();
    translate(x, y);
    rotate(tilt);
    arc(0, 0, 14, 18, -0.15, PI + 0.15, CHORD);
    popMatrix();
  } else if (emotion.equals("sweating")) {
    fill(255);
    float tilt = isLeftEye ? -0.18 : 0.18;
    pushMatrix();
    translate(x, y);
    rotate(tilt);
    arc(0, 0, 15, 19, -0.35, PI + 0.35, CHORD);
    popMatrix();
  } else {
    fill(255);
    ellipse(x, y, 14, 18);
  }
}

void drawSweatDrop(float x, float y) {
  float bob = sin(millis() * 0.012) * 2.5;
  float sy = y + bob;

  fill(80, 190, 255);
  stroke(0);
  strokeWeight(1.8);

  beginShape();
  vertex(x, sy - 8);
  bezierVertex(x + 7, sy + 1, x + 6, sy + 9, x, sy + 9);
  bezierVertex(x - 6, sy + 9, x - 7, sy + 1, x, sy - 8);
  endShape(CLOSE);
}

void drawArenaGrid() {
  if (isChristmasEvent) {
    // --- CHRISTMAS WINTER NIGHT ARENA ---
    // 1. Icy blue-slate grid lines
    stroke(#153442);
    strokeWeight(1.5);
    for (float x = 0; x <= ARENA_W; x += 80) line(x, 0, x, ARENA_H);
    for (float y = 0; y <= ARENA_H; y += 80) line(0, y, ARENA_W, y);

    // 2. Soft snowdrift patches & fallen snowflakes across the ground
    for (int gx = 120; gx < ARENA_W; gx += 240) {
      for (int gy = 120; gy < ARENA_H; gy += 240) {
        float ox = ((gx * 37 + gy * 13) % 90) - 45;
        float oy = ((gx * 19 + gy * 41) % 90) - 45;
        float bx = gx + ox;
        float by = gy + oy;

        // Subtle snow mound
        noStroke();
        fill(#183c4c, 150);
        ellipse(bx, by, 52, 22);

        // Tiny 6-point ground frost crystal
        stroke(#3b7891);
        strokeWeight(1.5);
        line(bx - 6, by - 4, bx + 6, by - 4);
        line(bx - 3, by - 9, bx + 3, by + 1);
        line(bx - 3, by + 1, bx + 3, by - 9);
      }
    }

    // 4. Giant decorated Christmas tree landmark in the center of the arena
    drawCenterChristmasTree(ARENA_W / 2, ARENA_H / 2);

    // 3. Snowy white-ice arena wall with twinkling red/green/gold holiday lights!
    noFill();
    stroke(#7ec8e3);
    strokeWeight(8);
    rect(0, 0, ARENA_W, ARENA_H);

    color[] bulbColors = { #ff3b3b, #38e06c, #ffd633, #4dd2ff };
    noStroke();
    int idx = 0;
    for (float x = 80; x < ARENA_W; x += 120) {
      float twinkle = (sin(millis() * 0.006 + idx) > 0) ? 255 : 110;
      fill(bulbColors[idx % bulbColors.length], twinkle);
      ellipse(x, 0, 12, 12);
      ellipse(x, ARENA_H, 12, 12);
      idx++;
    }
    for (float y = 80; y < ARENA_H; y += 120) {
      float twinkle = (sin(millis() * 0.006 + idx) > 0) ? 255 : 110;
      fill(bulbColors[idx % bulbColors.length], twinkle);
      ellipse(0, y, 12, 12);
      ellipse(ARENA_W, y, 12, 12);
      idx++;
    }
  } else if (isHalloweenEvent) {
    // --- HALLOWEEN SPOOKY NIGHT ARENA ---
    stroke(#26173b);
    strokeWeight(1.5);
    for (float x = 0; x <= ARENA_W; x += 80) line(x, 0, x, ARENA_H);
    for (float y = 0; y <= ARENA_H; y += 80) line(0, y, ARENA_W, y);

    // Scattered mini pumpkins & dead grass tufts
    for (int gx = 120; gx < ARENA_W; gx += 240) {
      for (int gy = 120; gy < ARENA_H; gy += 240) {
        float ox = ((gx * 37 + gy * 13) % 90) - 45;
        float oy = ((gx * 19 + gy * 41) % 90) - 45;
        float bx = gx + ox;
        float by = gy + oy;

        noStroke();
        fill(#ff7518, 95);
        ellipse(bx, by, 14, 11);
        fill(#2e7546, 130);
        rect(bx - 1.5, by - 8, 3, 4);
      }
    }

    // Glowing purple-and-orange spooky border
    noFill();
    stroke(#8a2be2);
    strokeWeight(8);
    rect(0, 0, ARENA_W, ARENA_H);

    drawCenterJackOLantern(ARENA_W / 2, ARENA_H / 2);
  } else {
    // --- REGULAR NIGHT GRASSLANDS ARENA ---
    stroke(#143620);
    strokeWeight(1.5);
    for (float x = 0; x <= ARENA_W; x += 80) line(x, 0, x, ARENA_H);
    for (float y = 0; y <= ARENA_H; y += 80) line(0, y, ARENA_W, y);

    stroke(#1b472a);
    strokeWeight(2);
    for (int gx = 120; gx < ARENA_W; gx += 240) {
      for (int gy = 120; gy < ARENA_H; gy += 240) {
        float ox = ((gx * 37 + gy * 13) % 90) - 45;
        float oy = ((gx * 19 + gy * 41) % 90) - 45;
        float bx = gx + ox;
        float by = gy + oy;

        line(bx, by, bx - 6, by - 12);
        line(bx, by, bx, by - 15);
        line(bx, by, bx + 6, by - 12);
      }
    }

    noFill();
    stroke(#28663d);
    strokeWeight(8);
    rect(0, 0, ARENA_W, ARENA_H);
  }
}

void drawCenterChristmasTree(float cx, float cy) {
  pushMatrix();
  translate(cx, cy);

  // 1. Wooden tree trunk
  fill(#5c381c);
  stroke(0);
  strokeWeight(2.5);
  rectMode(CENTER);
  rect(0, 78, 36, 44, 4);
  rectMode(CORNER);

  // 2. Three layered evergreen pine tiers
  stroke(0);
  strokeWeight(2.5);

  fill(#135e34); // Bottom tier
  triangle(-110, 62, 110, 62, 0, -35);

  fill(#197843); // Middle tier
  triangle(-88, 12, 88, 12, 0, -82);

  fill(#219454); // Top tier
  triangle(-64, -38, 64, -38, 0, -125);

  // 3. Twinkling colorful ornaments across the branches
  float[][] ornaments = {
    {-55, 45}, {0, 48}, {58, 44}, {-28, 28}, {30, 30},
    {-42, -2}, {0, -5}, {44, 0}, {-18, -22}, {22, -20},
    {-26, -52}, {24, -50}, {0, -75}
  };
  color[] ornCols = { #ff3b3b, #ffd633, #4dd2ff, #ff66b3, #b366ff };

  for (int i = 0; i < ornaments.length; i++) {
    float ox = ornaments[i][0];
    float oy = ornaments[i][1];
    float glow = (sin(millis() * 0.007 + i * 1.3) > 0) ? 255 : 150;

    fill(ornCols[i % ornCols.length], glow);
    stroke(0);
    strokeWeight(1.5);
    ellipse(ox, oy, 13, 13);
  }

  // 4. Glowing golden 5-point star on top
  float starY = -136;
  float starPulse = 36 + sin(millis() * 0.008) * 6;
  noStroke();
  fill(#ffe047, 70);
  ellipse(0, starY, starPulse, starPulse);

  fill(#ffd633);
  stroke(0);
  strokeWeight(2);
  beginShape();
  for (int s = 0; s < 10; s++) {
    float r = (s % 2 == 0) ? 18 : 8;
    float a = -HALF_PI + s * (TWO_PI / 10.0);
    vertex(cos(a) * r, starY + sin(a) * r);
  }
  endShape(CLOSE);

  popMatrix();
}

void drawCenterJackOLantern(float cx, float cy) {
  pushMatrix();
  translate(cx, cy);
  
  // Eerie orange ground glow
  noStroke();
  fill(#ff7518, 28);
  ellipse(0, 10, 320, 320);
  
  // Green stem
  fill(#2b6e35);
  stroke(0);
  strokeWeight(2.5);
  rect(-10, -95, 20, 24, 4);
  
  // Layered pumpkin ribs
  fill(#e65c00);
  ellipse(-48, 0, 75, 135);
  ellipse(48, 0, 75, 135);
  fill(#ff7518);
  ellipse(0, 0, 95, 145);
  
  // Glowing yellow Jack-o'-Lantern face
  float flicker = 210 + sin(millis() * 0.02) * 45;
  fill(#ffe033, flicker);
  noStroke();
  triangle(-32, -25, -12, -25, -22, -45); // Left eye
  triangle(12, -25, 32, -25, 22, -45);    // Right eye
  arc(0, 10, 75, 55, 0.15, PI - 0.15);    // Spooky grin
  
  popMatrix();
}

void drawHUD() {
  fill(230, 245, 235);
  textSize(16);
  textAlign(LEFT, TOP);
  String hudDisplay = abbreviateBigInt(player.number).text;
  text("WASD / Arrows: Move  |  Click: Shoot  |  ESC: Title  |  Number: " + hudDisplay + " (" + player.number.toString() + ")", 15, 15);

  // --- UPGRADED MINIMAP ---
  float mapSize = 180;
  float mx = width - mapSize - 18;
  float my = 18;

  // 1. Dark night-meadow radar frame with subtle outer glow
  noFill();
  stroke(#38a861, 70);
  strokeWeight(5);
  rect(mx - 2, my - 2, mapSize + 4, mapSize + 4, 10);

  fill(#07150c, 235);
  stroke(#2e7546);
  strokeWeight(2);
  rect(mx, my, mapSize, mapSize, 8);

  // 2. Subtle sector grid lines inside minimap
  stroke(#143620);
  strokeWeight(1);
  for (int i = 1; i < 4; i++) {
    float step = (mapSize / 4.0) * i;
    line(mx + step, my + 2, mx + step, my + mapSize - 2);
    line(mx + 2, my + step, mx + mapSize - 2, my + step);
  }

  // 3. Camera viewport box showing what your screen currently sees
  float viewW = width / CAM_ZOOM;
  float viewH = height / CAM_ZOOM;
  float camX = constrain(player.x - viewW / 2, 0, ARENA_W - viewW);
  float camY = constrain(player.y - viewH / 2, 0, ARENA_H - viewH);

  fill(255, 14);
  stroke(255, 70);
  strokeWeight(1);
  rect(
    mx + (camX / ARENA_W) * mapSize,
    my + (camY / ARENA_H) * mapSize,
    (viewW / ARENA_W) * mapSize,
    (viewH / ARENA_H) * mapSize
    );

  // 4. Color-coded power-ups & ACID hazards on minimap
  noStroke();
  for (PowerUp p : powerUps) {
    float px = mx + (p.x / ARENA_W) * mapSize;
    float py = my + (p.y / ARENA_H) * mapSize;

    if (p.type == 8) {
      // ACID hazard: toxic lime blip
      fill(150, 255, 25, 210);
      ellipse(px, py, 4.5, 4.5);
    } else if (p.type == 3 || p.type == 5 || p.type == 9) {
      // Rare orbs (FIB, x2, PHI): bright pulsing dot
      float pulse = 5.5 + sin(millis() * 0.01) * 1.5;
      fill(p.type == 3 ? color(190, 90, 255) : (p.type == 9 ? #d8a6ff : color(255, 190, 50)));
      ellipse(px, py, pulse, pulse);
    } else {
      // Standard power-ups (+10%, +50%, x1.5, SPD, RPD, SHD)
      fill(80, 230, 130, 180);
      ellipse(px, py, 3.5, 3.5);
    }
  }

  // 5. Mysterious bots (uniform neutral dots so you still can't tell who is kind vs aggressive!)
  for (Bot b : bots) {
    float bx = mx + (b.x / ARENA_W) * mapSize;
    float by = my + (b.y / ARENA_H) * mapSize;
    fill(230, 240, 235, 210);
    ellipse(bx, by, 5.5, 5.5);
  }

  // 6. Player directional pointer arrow facing your aim/cursor
  float plx = mx + (player.x / ARENA_W) * mapSize;
  float ply = my + (player.y / ARENA_H) * mapSize;
  float worldMouseX = (mouseX / CAM_ZOOM) + camX;
  float worldMouseY = (mouseY / CAM_ZOOM) + camY;
  float aimAngle = atan2(worldMouseY - player.y, worldMouseX - player.x);

  pushMatrix();
  translate(plx, ply);
  rotate(aimAngle);
  fill(80, 185, 255);
  stroke(0);
  strokeWeight(1.2);
  triangle(7, 0, -5, -4.5, -5, 4.5);
  popMatrix();

  // 7. Compact legend & coordinates right below the minimap
  textAlign(RIGHT, TOP);
  textSize(11);
  fill(160, 210, 180);
  text("X:" + int(player.x) + "  Y:" + int(player.y), mx + mapSize, my + mapSize + 6);

  textAlign(LEFT, TOP);
  fill(190, 90, 255);
  text("Rare", mx, my + mapSize + 6);
  fill(150, 255, 25);
  text("Acid", mx + 48, my + mapSize + 6);
  fill(230, 240, 235);
  text("Bot", mx + 94, my + mapSize + 6);

  // Bottom-center radial countdown timers
  drawBuffTimers();
}
void drawBuffTimers() {
  int now = millis();
  ArrayList labels = new ArrayList();
  ArrayList remaining = new ArrayList();
  ArrayList durations = new ArrayList();
  ArrayList colors = new ArrayList();
  if (now < player.speedBoostUntil) {
    labels.add("SPD");
    remaining.add(player.speedBoostUntil - now);
    durations.add(5000);
    colors.add(color(80, 215, 255));
  }
  if (now < player.rapidFireUntil) {
    labels.add("RPD");
    remaining.add(player.rapidFireUntil - now);
    durations.add(4500);
    colors.add(color(255, 75, 85));
  }
  if (now < player.shieldUntil) {
    labels.add("SHD");
    remaining.add(player.shieldUntil - now);
    durations.add(6000);
    colors.add(color(85, 145, 255));
  }
  if (now < player.piBuffUntil) {
    labels.add("PI");
    remaining.add(player.piBuffUntil - now);
    durations.add(5000);
    colors.add(#4dd2ff);
  }
  int count = labels.size();
  if (count == 0) return;
  float spacing = 86;
  float startX = width / 2.0 - ((count - 1) * spacing) / 2.0;
  float cy = height - 48;
  for (int i = 0; i < count; i++) {
    float cx = startX + i * spacing;
    float rem = (float)(int)remaining.get(i);
    float dur = (float)(int)durations.get(i);
    float frac = constrain(rem / dur, 0, 1);
    float secs = rem / 1000.0;
    drawRadialTimer(cx, cy, 28, frac, (String)labels.get(i), secs, (color)(int)colors.get(i));
  }
}
void drawRadialTimer(float x, float y, float radius, float fraction, String label, float secsLeft, color ringCol) {
  float dia = radius * 2;
  fill(#091a0f, 225);
  stroke(255, 35);
  strokeWeight(4);
  ellipse(x, y, dia, dia);
  if (fraction > 0) {
    noFill();
    stroke(ringCol);
    strokeWeight(4.5);
    strokeCap(ROUND);
    arc(x, y, dia, dia, -HALF_PI, -HALF_PI + TWO_PI * fraction);
  }
  textAlign(CENTER, CENTER);
  fill(ringCol);
  textSize(13);
  text(label, x, y - 6);
  fill(235);
  textSize(11);
  text(nf(secsLeft, 1, 1) + "s", x, y + 9);
}

void drawSnowfall() {
  if (!isChristmasEvent) return;
  noStroke();
  fill(255, 175);
  for (int i = 0; i < 65; i++) {
    float sx = ((i * 197.3) + millis() * 0.03 * (1 + (i % 3) * 0.4) + sin(millis() * 0.002 + i) * 18) % width;
    float sy = ((i * 131.7) + millis() * 0.06 * (1 + (i % 4) * 0.35)) % height;
    float sz = 2.5 + (i % 3) * 1.5;
    ellipse(sx, sy, sz, sz);
  }
}
