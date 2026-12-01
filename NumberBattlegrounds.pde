import java.math.BigInteger;
import java.util.ArrayList;
import processing.sound.*;

// Color palette mapped to digits 0 through 9
color[] digitColors = {
  color(0, 0, 0), // 0: Black
  color(255, 0, 0), // 1: Red
  color(255, 140, 0), // 2: Orange
  color(230, 200, 0), // 3: Yellow
  color(0, 180, 0), // 4: Green
  color(0, 200, 220), // 5: Cyan
  color(75, 0, 130), // 6: Indigo
  color(148, 0, 211), // 7: Violet
  color(255, 105, 180), // 8: Pink
  color(210, 180, 140)  // 9: Tan
};

float ARENA_W = 3200;
float ARENA_H = 3200;
float CAM_ZOOM = 0.62;
PFont numberFont;
boolean isChristmasEvent = false;
boolean isHalloweenEvent = false;
boolean isAprilFoolsEvent = false;
int nextAprilFoolsEvent = 0;
int aprilGlideUntil = 0;
Player aprilGlider = null;
float aprilGlideTargetX, aprilGlideTargetY;
SoundFile bgMusic;
boolean isMuted = false;
String gameState = "TITLE"; // "TITLE" or "PLAYING"
Player player;
ArrayList<Bot> bots = new ArrayList<Bot>();
ArrayList<Bullet> bullets = new ArrayList<Bullet>();
ArrayList<PowerUp> powerUps = new ArrayList<PowerUp>();
boolean moveUp, moveDown, moveLeft, moveRight;
int lastBotSpawn = 0;
int lastPowerSpawn = 0;

void setup() {
  fullScreen();
  numberFont = createFont("Arial Black", 90);
  resetWorld();

  int m = month();
  int d = day();
  isChristmasEvent = (m == 12 && d >= 13) || (m == 1 && d <= 27);
  isHalloweenEvent = (m == 10 && d >= 15) || (m == 11 && d <= 2);
  isAprilFoolsEvent = (m == 4 && d == 1);

  String trackName = "music.wav";
  if (isChristmasEvent) trackName = "music_ch.wav";
  else if (isHalloweenEvent) trackName = "music_hw.wav";

  bgMusic = new SoundFile(this, trackName);
  bgMusic.loop();
}

void resetWorld() {
  player = new Player(ARENA_W / 2, ARENA_H / 2, BigInteger.ONE);
  bots.clear();
  bullets.clear();
  powerUps.clear();

  for (int i = 0; i < 18; i++) spawnBot();
  for (int i = 0; i < 34; i++) spawnPowerUp();
}

void draw() {
  if (isChristmasEvent) background(#0b1d26);
  else if (isHalloweenEvent) background(#140c1f); // Spooky midnight purple
  else background(#0d2415);

  if (gameState.equals("TITLE")) {
    updateArenaSimulation(false);
    drawTitleScreen();
    return;
  }

  if (gameState.equals("GAMEOVER")) {
    updateArenaSimulation(false); // Bots keep battling in the background!
    drawGameOverScreen();
    return;
  }

  float viewW = width / CAM_ZOOM;
  float viewH = height / CAM_ZOOM;

  float camX = constrain(player.x - viewW / 2, 0, ARENA_W - viewW);
  float camY = constrain(player.y - viewH / 2, 0, ARENA_H - viewH);

  float worldMouseX = (mouseX / CAM_ZOOM) + camX;
  float worldMouseY = (mouseY / CAM_ZOOM) + camY;

  pushMatrix();
  scale(CAM_ZOOM);
  translate(-camX, -camY);

  drawArenaGrid();

  // Update human player
  float currentSpeed = player.getEffectiveSpeed();
  float vx = 0, vy = 0;
  if (moveLeft)  vx -= currentSpeed;
  if (moveRight) vx += currentSpeed;
  if (moveUp)    vy -= currentSpeed;
  if (moveDown)  vy += currentSpeed;

  player.x = constrain(player.x + vx, 45, ARENA_W - 45);
  player.y = constrain(player.y + vy, 50, ARENA_H - 50);
  player.lookAt(worldMouseX, worldMouseY);
  player.updateBlink();
  player.updateEmotion(player, bots);

  if (mousePressed && millis() < player.rapidFireUntil && frameCount % 6 == 0) {
    player.shootToward(worldMouseX, worldMouseY);
  }

  // Run shared arena simulation with the human player active
  updateArenaSimulation(true);

  // April Fools Event (4/1): unpredictable X-only, Y-only, or X+Y random teleport per frame!
  if (isAprilFoolsEvent) {
    updateAprilFoolsChaos();
  }

  // Draw everything in world space
  for (PowerUp p : powerUps) p.display();
  for (Bullet b : bullets) b.display();
  for (Bot bot : bots) bot.display();
  player.display();

  popMatrix();
  drawHUD();
}

void updateArenaSimulation(boolean includeHuman) {
  // Spawn bots and powerups
  if (millis() - lastBotSpawn > 2200 && bots.size() < 20) {
    spawnBot();
    lastBotSpawn = millis();
  }
  if (millis() - lastPowerSpawn > 1300 && powerUps.size() < 42) {
    spawnPowerUp();
    lastPowerSpawn = millis();
  }

  // Update power-ups & ACID pickups
  for (int i = powerUps.size() - 1; i >= 0; i--) {
    PowerUp p = powerUps.get(i);

    if (includeHuman && dist(player.x, player.y, p.x, p.y) < 42) {
      p.applyTo(player);
      powerUps.remove(i);
      continue;
    }

    for (Bot b : bots) {
      if (dist(b.x, b.y, p.x, p.y) < 42) {
        p.applyTo(b);
        powerUps.remove(i);
        break;
      }
    }
  }

  // Update bullets & shield deflections
  for (int i = bullets.size() - 1; i >= 0; i--) {
    Bullet b = bullets.get(i);
    b.update();

    if (b.isOffscreen()) {
      bullets.remove(i);
      continue;
    }

    if (includeHuman) {
      boolean playerShielded = millis() < player.shieldUntil;
      float playerHitRadius = playerShielded ? 51 : 35;

      if (b.owner != player && dist(b.x, b.y, player.x, player.y) < playerHitRadius) {
        if (playerShielded) {
          b.deflectFrom(player);
        } else {
          player.setNumber(player.number.subtract(b.damage));
          player.lastHitTime = millis();
          bullets.remove(i);

          // Check if player got eliminated ("oof")!
          if (player.number.compareTo(BigInteger.ZERO) <= 0) {
            b.owner.absorb(player.peakValue.divide(BigInteger.valueOf(4)).max(BigInteger.ONE));
            gameState = "GAMEOVER";
          }
        }
        continue;
      }
    }

    for (int j = bots.size() - 1; j >= 0; j--) {
      Bot bot = bots.get(j);
      boolean botShielded = millis() < bot.shieldUntil;
      float botHitRadius = botShielded ? 51 : 35;

      if (b.owner != bot && dist(b.x, b.y, bot.x, bot.y) < botHitRadius) {
        if (botShielded) {
          b.deflectFrom(bot);
        } else {
          bot.setNumber(bot.number.subtract(b.damage));
          bot.lastHitTime = millis();
          bullets.remove(i);

          if (bot.number.compareTo(BigInteger.ZERO) <= 0) {
            BigInteger reward = bot.peakValue.divide(BigInteger.valueOf(4)).max(BigInteger.ONE);
            b.owner.absorb(reward);
            bots.remove(j);
          }
        }
        break;
      }
    }
  }

  // Update bot AI & collisions
  for (int i = bots.size() - 1; i >= 0; i--) {
    Bot bot = bots.get(i);
    bot.thinkAndMove(player, bots);
    bot.updateBlink();
    bot.updateEmotion(player, bots);

    if (includeHuman && dist(player.x, player.y, bot.x, bot.y) < 40) {
      if (player.number.compareTo(bot.number) >= 0) {
        BigInteger reward = bot.number.divide(BigInteger.valueOf(4)).max(BigInteger.ONE);
        player.absorb(reward);
        bots.remove(i);
        continue;
      } else {
        float push = atan2(player.y - bot.y, player.x - bot.x);
        player.x = constrain(player.x + cos(push) * 32, 45, ARENA_W - 45);
        player.y = constrain(player.y + sin(push) * 32, 50, ARENA_H - 50);
        if (millis() >= player.shieldUntil) {
          player.lastHitTime = millis();
        }
      }
    }

    for (int j = bots.size() - 1; j >= 0; j--) {
      if (i == j || i >= bots.size()) continue;
      Bot other = bots.get(j);
      if (dist(bot.x, bot.y, other.x, other.y) < 35 && bot.number.compareTo(other.number) > 0) {
        BigInteger reward = other.number.divide(BigInteger.valueOf(4)).max(BigInteger.ONE);
        bot.absorb(reward);
        bots.remove(j);
        if (j < i) i--;
      }
    }
  }
}

void mousePressed() {
  if (gameState.equals("TITLE")) {
    // Check if player clicked the centered PLAY button
    float btnW = 240;
    float btnH = 62;
    float btnX = width / 2;
    float btnY = height / 2 + 95;

    if (abs(mouseX - btnX) <= btnW / 2 && abs(mouseY - btnY) <= btnH / 2) {
      resetWorld();
      gameState = "PLAYING";
    }
    return;
  }

  if (gameState.equals("GAMEOVER")) {
    float btnW = 240;
    float btnH = 62;
    float btnX = width / 2;
    float btnY = height / 2 + 85;

    if (abs(mouseX - btnX) <= btnW / 2 && abs(mouseY - btnY) <= btnH / 2) {
      resetWorld();
      gameState = "PLAYING";
    }
    return;
  }

  float viewW = width / CAM_ZOOM;
  float viewH = height / CAM_ZOOM;
  float camX = constrain(player.x - viewW / 2, 0, ARENA_W - viewW);
  float camY = constrain(player.y - viewH / 2, 0, ARENA_H - viewH);

  player.shootToward((mouseX / CAM_ZOOM) + camX, (mouseY / CAM_ZOOM) + camY);
}

void spawnBot() {
  BigInteger base = player.number.max(BigInteger.ONE);
  int mult = int(random(1, 4));
  BigInteger val = base.multiply(BigInteger.valueOf(mult)).divide(BigInteger.valueOf(2)).max(BigInteger.ONE);

  float bx = random(80, ARENA_W - 80);
  float by = random(80, ARENA_H - 80);
  if (dist(bx, by, player.x, player.y) < 300) {
    bx = (bx + 600) % (ARENA_W - 160) + 80;
  }
  bots.add(new Bot(bx, by, val));
}

void spawnPowerUp() {
  float px = random(80, ARENA_W - 80);
  float py = random(80, ARENA_H - 80);

  float roll = random(100);
  int type;
  if (roll < 4) {
    type = 3;  // 4% Rare FIB
  } else if (roll < 10) {
    type = 5;  // 6% Rare x2 Double
  } else if (roll < 19) {
    type = 9;  // 9% Light Purple PHI (x1.618)
  } else if (roll < 30) {
    type = 10; // 11% Sky-Blue PI (x1.314 + 360° Circle Burst!)
  } else if (roll < 42) {
    type = 1;  // 12% x1.5 Boost
  } else if (roll < 53) {
    type = 8;  // 11% ACID Power-Down
  } else if (roll < 64) {
    type = 4;  // 11% +50% Boost
  } else if (roll < 75) {
    type = 6;  // 11% RPD Rapid-Fire
  } else if (roll < 85) {
    type = 7;  // 10% SHD Shield
  } else if (roll < 93) {
    type = 2;  // 8% SPD Speed Boost
  } else {
    type = 0;  // 7% +10% Common Boost
  }

  if (isChristmasEvent && random(100) < 10) {
    powerUps.add(new PowerUp(px, py, 11)); // Festive Holiday Gift Box!
    return;
  }

  if (isHalloweenEvent && random(100) < 10) {
    powerUps.add(new PowerUp(px, py, 12)); // Trick-or-Treat Candy!
    return;
  }

  powerUps.add(new PowerUp(px, py, type));
}

void keyPressed() {
  if (gameState.equals("TITLE")) {
    if (key == ENTER || key == RETURN || key == ' ') {
      resetWorld();
      gameState = "PLAYING";
    }
    return;
  }

  // Press ESC or P to return to the Title Screen
  if (key == ESC) {
    key = 0; // Prevent Processing from closing the window
    gameState = "TITLE";
    return;
  }

  // Press M to mute or unmute the background music
  if (key == 'm' || key == 'M') {
    isMuted = !isMuted;
    if (bgMusic != null) {
      if (isMuted) bgMusic.pause();
      else bgMusic.loop();
    }
    return;
  }

  if (key == 'a' || key == 'A' || keyCode == LEFT)  moveLeft = true;
  if (key == 'd' || key == 'D' || keyCode == RIGHT) moveRight = true;
  if (key == 'w' || key == 'W' || keyCode == UP)    moveUp = true;
  if (key == 's' || key == 'S' || keyCode == DOWN)  moveDown = true;
}

void keyReleased() {
  if (key == 'a' || key == 'A' || keyCode == LEFT)  moveLeft = false;
  if (key == 'd' || key == 'D' || keyCode == RIGHT) moveRight = false;
  if (key == 'w' || key == 'W' || keyCode == UP)    moveUp = false;
  if (key == 's' || key == 'S' || keyCode == DOWN)  moveDown = false;
}

void updateAprilFoolsChaos() {
  int now = millis();

  // 1. If a fighter is currently "smoothly drifting away", glide them toward their random destination
  if (now < aprilGlideUntil && aprilGlider != null) {
    aprilGlider.x = lerp(aprilGlider.x, aprilGlideTargetX, 0.045);
    aprilGlider.y = lerp(aprilGlider.y, aprilGlideTargetY, 0.045);
  }

  // 2. Trigger a new unpredictable anomaly!
  if (now >= nextAprilFoolsEvent) {
    nextAprilFoolsEvent = now + int(random(100, 900));

    // Build a list of all active fighters (player + bots)
    ArrayList<Player> everyone = new ArrayList<Player>();
    if (gameState.equals("PLAYING")) everyone.add(player);
    everyone.addAll(bots);
    if (everyone.size() == 0) return;

    int chaosType = int(random(8));

    if (chaosType == 0) {
      // CHAOS A: Instant X-only, Y-only, or X+Y teleport for random fighters!
      for (Player p : everyone) {
        if (random(1.0) < 0.65) { // Affects a random subset each wave
          int axisMode = int(random(3)); // 0 = X only, 1 = Y only, 2 = Both
          if (axisMode == 0 || axisMode == 2) p.x = random(60, ARENA_W - 60);
          if (axisMode == 1 || axisMode == 2) p.y = random(60, ARENA_H - 60);
        }
      }
    } else if (chaosType == 1 && everyone.size() >= 2) {
      // CHAOS B: Position Swap! Two random fighters trade exact coordinates
      int idxA = int(random(everyone.size()));
      int idxB = int(random(everyone.size()));
      while (idxB == idxA) idxB = int(random(everyone.size()));

      Player a = everyone.get(idxA);
      Player b = everyone.get(idxB);

      float tempX = a.x;
      float tempY = a.y;
      a.x = b.x;
      a.y = b.y;
      b.x = tempX;
      b.y = tempY;
    } else if (chaosType == 2) {
      // CHAOS C: Smoothly drifting away! Picks a fighter to glide smoothly to a random spot
      aprilGlider = everyone.get(int(random(everyone.size())));
      int axisMode = int(random(3));
      aprilGlideTargetX = (axisMode == 0 || axisMode == 2) ? random(80, ARENA_W - 80) : aprilGlider.x;
      aprilGlideTargetY = (axisMode == 1 || axisMode == 2) ? random(80, ARENA_H - 80) : aprilGlider.y;
      aprilGlideUntil = now + int(random(1400, 3200));
    } else if (chaosType == 4) {
      // CHAOS E: Any random size! From tiny 28px micro-numbers to massive 240px titans
      for (Player p : everyone) {
        if (random(1.0) < 0.45) {
          p.aprilCustomSize = random(1.0) < 0.5 ? random(28, 52) : random(140, 240);
          p.aprilSizeUntil = now + int(random(2200, 5500));
        }
      }
    } else if (chaosType == 5) {
      // CHAOS F: Any random color (solid neon/pastel/dark or full chaotic disco mode!)
      for (Player p : everyone) {
        if (random(1.0) < 0.55) {
          p.aprilDiscoMode = random(1.0) < 0.25; // 25% chance each digit flashes random colors
          p.aprilCustomColor = color(random(40, 255), random(40, 255), random(40, 255));
          p.aprilColorUntil = now + int(random(2500, 6000));
        }
      }
    } else if (chaosType == 6) {
      // CHAOS G: Random score set to a random power of 10 or power of 2 (all the way up to NQt!)
      for (Player p : everyone) {
        if (random(1.0) < 0.35) {
          BigInteger newScore;
          if (random(1.0) < 0.5) {
            // Random power of 10: 10^0 (1) up to 10^180 (1.00NQt)
            int exp10 = int(random(0, 181));
            newScore = BigInteger.TEN.pow(exp10);
          } else {
            // Random power of 2: 2^0 (1) up to 2^598 (~1.03NQt)
            int exp2 = int(random(0, 599));
            newScore = BigInteger.valueOf(2).pow(exp2);
          }
          p.setNumber(newScore);
        }
      }
    } else if (chaosType == 7) {
      // CHAOS H: Text-scramble prank (either "3FIVE" word-digits OR a massive keyboard smash!)
      String keys = "asdfghjklqwertyuiopzxcvbnmASDFGHJKLQWERTYUIOPZXCVBNM1234567890!@#$%^&*";
      for (Player p : everyone) {
        if (random(1.0) < 0.5) {
          if (random(1.0) < 0.5) {
            // Option A: Word-digits (e.g., 35 -> 3FIVE)
            p.aprilWordDigitsUntil = now + int(random(2800, 6500));
          } else {
            // Option B: Extremely long random keyboard smash
            int smashLen = int(random(18, 42));
            String smash = "";
            for (int k = 0; k < smashLen; k++) {
              smash += keys.charAt(int(random(keys.length())));
            }
            p.aprilKeysmashText = smash;
            p.aprilKeysmashUntil = now + int(random(1800, 4200));
          }
        }
      }
    } else {
      // CHAOS D: Single-target sudden warp (one unlucky player/bot gets warped out of nowhere)
      Player victim = everyone.get(int(random(everyone.size())));
      int axisMode = int(random(3));
      if (axisMode == 0 || axisMode == 2) victim.x = random(60, ARENA_W - 60);
      if (axisMode == 1 || axisMode == 2) victim.y = random(60, ARENA_H - 60);
    }
  }
}
