class Bot extends Player {
  float aggro; // 0.0 (0% kind/pacifist) to 1.0 (100% toxic/hyper-aggressive)
  int lastShotTime = 0;
  int shootCooldown;
  float strafeDir;

  // Moving orbit waypoint & smooth steering state
  float orbitTheta = random(TWO_PI);
  float moveAngle = random(TWO_PI);
  float lastCheckX, lastCheckY;
  int nextStuckCheck = 0;
  int unstuckUntil = 0;

  // Speech & apology state
  String speechText = "";
  int speechUntil = 0;
  int nextChatTime = 0;
  String lastSpokenState = "";
  int apologizingUntil = 0;

  String[] idlePhrases = {
    "...", "nice night", "just chilling", "looking for orbs", "so quiet", "hm?",
    "where is everyone", "la la la", "nice grass", "big arena", "vibing", "any fibs around?"
  };
  String[] kindPhrases = {
    "hi!", "have a good day", "i wont hurt u", "peace :)", "stay safe", "nice number",
    "u can have that orb", "gl hf", "friendly!", "looking good", "dont worry im chill"
  };
  String[] huntPhrases = {
    "come here", "found u", "easy points", "u look tasty", "dont run", "gotcha",
    "give me ur digits", "nowhere to hide", "my points now", "stop running"
  };
  String[] tauntPhrases = {
    "too slow", "cant catch me", "skill issue", "so big so slow", "lol", "get dizzy", "HAHA",
    "missed me", "u cant aim", "nice try", "so heavy lol", "orbiting u", "ez"
  };
  String[] apologyPhrases = {
    "my bad!", "sorry sorry!", "jk jk chill!", "i take it back!", "pls dont shoot", "wrong number sorry",
    "i was kidding!", "mercy pls", "ok ok u win", "calm down!!"
  };
  String[] nervousPhrases = {
    "uh oh...", "pls dont see me", "stay away", "gulp", "too close...", "monkaS",
    "pretend im grass", "dont look at me", "scary...", "sweating rn"
  };
  String[] scaredPhrases = {
    "NOOO", "im too young", "leave me alone!", "help!!", "im sorry!!", "aaaa",
    "STOP CHASING ME", "not my digits!!", "spare me pls", "im just a small number!"
  };
  String[] orbPhrases = {
    "ooh shiny", "mine", "nice!", "speedy", "i see it", "dibs"
  };
  String[] moviePhrases = {
    "grabbing popcorn", "absolute cinema", "oooh drama", "best movie ever",
    "pass the popcorn", "10/10 fight", "who wins tho", "front row seats!",
    "peak entertainment", "popcorn time", "better than netflix"
  };
  String[] xmasPhrases = {
    "merry christmas!", "ho ho ho", "so snowy", "where is santa",
    "happy holidays!", "cold digits brrr", "tis the season :)"
  };
  String[] hwPhrases = {
    "boo!", "happy halloween", "spooky night", "trick or treat",
    "im a ghost", "too spooky", "want some candy?"
  };

  Bot(float x, float y, BigInteger startNum) {
    super(x, y, startNum);

    this.aggro = random(0.0, 1.0);
    this.speed = lerp(2.1, 3.6, aggro);
    this.shootCooldown = int(lerp(2400, 380, aggro));
    this.strafeDir = random(1) < 0.5 ? -1 : 1;
    this.nextChatTime = millis() + int(random(1500, 5000));

    this.lastCheckX = x;
    this.lastCheckY = y;
    this.nextStuckCheck = millis() + 600;
  }

  void thinkAndMove(Player human, ArrayList<Bot> allBots) {
    int now = millis();

    // 1. Detect if the bot has barely moved over 0.6s
    if (now >= nextStuckCheck) {
      if (dist(x, y, lastCheckX, lastCheckY) < 14) {
        strafeDir *= -1;
        moveAngle = atan2(ARENA_H / 2 - y, ARENA_W / 2 - x) + random(-0.5, 0.5);
        unstuckUntil = now + 700;
      }
      lastCheckX = x;
      lastCheckY = y;
      nextStuckCheck = now + 600;
    }

    // 2. Find nearest player/bot
    Player nearest = human;
    float bestDist = dist(x, y, human.x, human.y);

    for (Bot other : allBots) {
      if (other == this) continue;
      float d = dist(x, y, other.x, other.y);
      if (d < bestDist) {
        bestDist = d;
        nearest = other;
      }
    }

    lookAt(nearest.x, nearest.y);
    float angleToTarget = atan2(nearest.y - y, nearest.x - x);
    float moveSpd = getEffectiveSpeed();
    boolean hasSpeedBuff = now < speedBoostUntil;

    boolean targetIsLarger = nearest.number.compareTo(number) > 0;
    boolean targetIsMuchLarger = nearest.number.compareTo(number.multiply(BigInteger.valueOf(2))) >= 0;
    boolean targetIsSmallerOrEqual = nearest.number.compareTo(number) <= 0;

    // Check if target is aggressive (either shooting rapidly, chasing/angry, or a high-aggro bot)
    boolean targetIsAggressive = nearest.isShootingRapidly() ||
      nearest.emotion.equals("angry") ||
      (nearest instanceof Bot && ((Bot)nearest).aggro > 0.65);

    // If we were taunting (or about to) a larger player who turns out to be aggressive/rapid-firing, APOLOGIZE!
    if ((isTaunting() || now - lastHitTime < 900) && targetIsLarger && targetIsAggressive && aggro < 0.92) {
      triggerApology();
    }

    // 3. Check for nearby SPD power-ups if smaller & aggressive (and not currently apologizing)
    PowerUp nearestSpeedOrb = null;
    float bestOrbDist = 520;
    if (targetIsLarger && aggro > 0.25 && !hasSpeedBuff && !isApologizing()) {
      for (PowerUp p : powerUps) {
        if (p.type == 2) {
          float od = dist(x, y, p.x, p.y);
          if (od < bestOrbDist) {
            bestOrbDist = od;
            nearestSpeedOrb = p;
          }
        }
      }
    }

    // 3.5 Check if this bot is a pacifist watching a big fight from the sidelines
    boolean watchingMovie = false;
    float fightX = 0, fightY = 0;

    if (aggro <= 0.20 && now - lastHitTime > 2000 && !emotion.equals("sad")) {
      int nearbyBullets = 0;
      for (Bullet b : bullets) {
        if (b.owner != this && dist(x, y, b.x, b.y) < 480) {
          nearbyBullets++;
          fightX += b.x;
          fightY += b.y;
        }
      }

      if (nearbyBullets >= 3) {
        fightX /= nearbyBullets;
        fightY /= nearbyBullets;
        if (dist(x, y, fightX, fightY) > 150) {
          watchingMovie = true;
        }
      } else {
        ArrayList<Player> fighters = new ArrayList<Player>();
        if (dist(x, y, human.x, human.y) < 520) fighters.add(human);
        for (Bot b : allBots) {
          if (b != this && dist(x, y, b.x, b.y) < 520) fighters.add(b);
        }

        for (int a = 0; a < fighters.size() && !watchingMovie; a++) {
          for (int c = a + 1; c < fighters.size(); c++) {
            Player f1 = fighters.get(a);
            Player f2 = fighters.get(c);
            boolean intense = f1.emotion.equals("angry") || f2.emotion.equals("angry") ||
              f1.isShootingRapidly() || f2.isShootingRapidly() ||
              (now - f1.lastHitTime < 1500) || (now - f2.lastHitTime < 1500);

            if (intense && dist(f1.x, f1.y, f2.x, f2.y) < 300) {
              fightX = (f1.x + f2.x) / 2.0;
              fightY = (f1.y + f2.y) / 2.0;
              if (dist(x, y, fightX, fightY) > 170) {
                watchingMovie = true;
                break;
              }
            }
          }
        }
      }
    }

    String currentState = "idle";
    float desiredVx = cos(moveAngle);
    float desiredVy = sin(moveAngle);

    // 4. Movement steering
    if (now < unstuckUntil) {
      desiredVx = cos(moveAngle);
      desiredVy = sin(moveAngle);
    } else if (watchingMovie) {
      // Turn eyes toward the brawl & enjoy the movie with happy ^ ^ eyes!
      lookAt(fightX, fightY);
      happyUntil = now + 350;
      currentState = "movie";

      // Hover smoothly at a safe "front-row seat" distance (~270px from the fight)
      float distToFight = dist(x, y, fightX, fightY);
      float angleToFight = atan2(fightY - y, fightX - x);
      float radialAdjust = constrain((distToFight - 270) / 100.0, -0.8, 0.8);
      float swayAngle = angleToFight + HALF_PI * strafeDir;

      desiredVx = cos(swayAngle) * 0.4 + cos(angleToFight) * radialAdjust;
      desiredVy = sin(swayAngle) * 0.4 + sin(angleToFight) * radialAdjust;
    } else if (isApologizing() && targetIsLarger) {
      // Back away politely with curved retreat while apologizing
      float fleeAngle = angleToTarget + PI + (0.45 * strafeDir);
      desiredVx = cos(fleeAngle);
      desiredVy = sin(fleeAngle);
      currentState = "apology";
    } else if (nearestSpeedOrb != null) {
      float orbAngle = atan2(nearestSpeedOrb.y - y, nearestSpeedOrb.x - x);
      lookAt(nearestSpeedOrb.x, nearestSpeedOrb.y);
      desiredVx = cos(orbAngle);
      desiredVy = sin(orbAngle);
      currentState = "orb";
    } else if (targetIsLarger && (hasSpeedBuff || aggro >= 0.85) && aggro > 0.2 && bestDist < 480) {
      float orbitRadius = 155;
      float angularSpeed = (moveSpd / orbitRadius) * strafeDir;
      orbitTheta += angularSpeed;

      float goalX = constrain(nearest.x + cos(orbitTheta) * orbitRadius, 60, ARENA_W - 60);
      float goalY = constrain(nearest.y + sin(orbitTheta) * orbitRadius, 65, ARENA_H - 65);

      float angleToOrbitPoint = atan2(goalY - y, goalX - x);
      desiredVx = cos(angleToOrbitPoint);
      desiredVy = sin(angleToOrbitPoint);
      currentState = "taunting";

      if (aggro >= 0.95 || random(1.0) < aggro * 0.12) {
        triggerTaunt();
      }
    } else {
      float fleeRange = lerp(340, 110, aggro);
      float chaseRange = lerp(120, 500, aggro);

      if (targetIsLarger && bestDist < fleeRange) {
        float fleeAngle = angleToTarget + PI + (0.55 * strafeDir);
        desiredVx = cos(fleeAngle);
        desiredVy = sin(fleeAngle);
        currentState = targetIsMuchLarger && bestDist < 200 ? "scared" : "nervous";
      } else if (aggro > 0.25 && bestDist > 165 && bestDist < chaseRange) {
        float spiralAngle = angleToTarget + (0.28 * strafeDir);
        desiredVx = cos(spiralAngle);
        desiredVy = sin(spiralAngle);
        currentState = targetIsSmallerOrEqual ? "hunting" : "idle";
      } else {
        float orbitRadius = targetIsLarger ? 290 : 185;
        orbitTheta += (moveSpd * 0.65 / orbitRadius) * strafeDir;

        float goalX = constrain(nearest.x + cos(orbitTheta) * orbitRadius, 60, ARENA_W - 60);
        float goalY = constrain(nearest.y + sin(orbitTheta) * orbitRadius, 65, ARENA_H - 65);
        float angleToGoal = atan2(goalY - y, goalX - x);

        desiredVx = cos(angleToGoal);
        desiredVy = sin(angleToGoal);

        if (bestDist < 280 && aggro <= 0.15) {
          currentState = "kind";
        } else if (targetIsLarger && bestDist < 360) {
          currentState = "nervous";
        } else {
          currentState = "idle";
        }
      }

      if (targetIsMuchLarger && bestDist < 260 && aggro >= 0.95 && !isApologizing()) {
        currentState = "taunting";
        triggerTaunt();
      }
    }

    // 5. Soft wall-avoidance repulsion
    float wallMargin = 140;
    if (x < wallMargin)              desiredVx += (wallMargin - x) / wallMargin * 1.4;
    if (x > ARENA_W - wallMargin)    desiredVx -= (x - (ARENA_W - wallMargin)) / wallMargin * 1.4;
    if (y < wallMargin)              desiredVy += (wallMargin - y) / wallMargin * 1.4;
    if (y > ARENA_H - wallMargin)    desiredVy -= (y - (ARENA_H - wallMargin)) / wallMargin * 1.4;

    // 6. Normalize velocity & steer smoothly
    float mag = sqrt(desiredVx * desiredVx + desiredVy * desiredVy);
    if (mag > 0.001) {
      desiredVx /= mag;
      desiredVy /= mag;

      float targetHeading = atan2(desiredVy, desiredVx);
      float diff = atan2(sin(targetHeading - moveAngle), cos(targetHeading - moveAngle));
      moveAngle += diff * 0.18;
    }

    x = constrain(x + cos(moveAngle) * moveSpd, 45, ARENA_W - 45);
    y = constrain(y + sin(moveAngle) * moveSpd, 50, ARENA_H - 50);

    if (x <= 48 || x >= ARENA_W - 48 || y <= 53 || y >= ARENA_H - 53) {
      strafeDir *= -1;
    }

    // 7. Shooting behavior (bots stop firing while apologizing or watching a movie!)
    float shootRange = lerp(320, 560, aggro);
    boolean canShootTarget = false;

    if (!isApologizing() && !watchingMovie) {
      if (targetIsLarger && aggro > 0.02) {
        canShootTarget = true;
      } else if (aggro == 0.0 && targetIsLarger && bestDist < 150) {
        canShootTarget = true;
      } else if (targetIsSmallerOrEqual && aggro > 0.05) {
        canShootTarget = random(1.0) < aggro;
      }
    }

    if (canShootTarget && bestDist < shootRange && now - lastShotTime > shootCooldown) {
      float spread = lerp(0.22, 0.08, aggro);
      float aimAngle = angleToTarget + random(-spread, spread);

      BigInteger shotPower = number.divide(BigInteger.valueOf(12)).max(BigInteger.ONE);
      bullets.add(new Bullet(x, y, aimAngle, shotPower, this));
      recordShot();

      if (aggro >= 0.5 || targetIsLarger) {
        angryUntil = now + 550;
      }
      lastShotTime = now;
    }

    // 8. Update speech bubble
    updateSpeech(currentState);
  }

  void updateSpeech(String state) {
    int now = millis();

    if (isApologizing()) {
      state = "apology";
    } else if (emotion.equals("sad")) {
      state = "scared";
    } else if (emotion.equals("sweating") && !state.equals("taunting")) {
      state = "nervous";
    }

    boolean urgentState = state.equals("scared") || state.equals("taunting") || state.equals("apology");
    boolean stateChanged = !state.equals(lastSpokenState);

    if ((urgentState && stateChanged) || now >= nextChatTime) {
      sayForState(state);
      lastSpokenState = state;
      nextChatTime = now + int(random(3200, 7500));
    }
  }
  void sayForState(String state) {
    String[] pool = idlePhrases;
    if (state.equals("kind")) {
      pool = kindPhrases;
    } else if (state.equals("hunting")) {
      pool = huntPhrases;
    } else if (state.equals("taunting")) {
      pool = tauntPhrases;
    } else if (state.equals("apology")) {
      pool = apologyPhrases;
    } else if (state.equals("nervous")) {
      pool = nervousPhrases;
    } else if (state.equals("scared")) {
      pool = scaredPhrases;
    } else if (state.equals("orb")) {
      pool = orbPhrases;
    } else if (state.equals("movie")) {
      pool = moviePhrases;
    }
    String chosen = pool[int(random(pool.length))];
    if (random(1.0) < 0.8) {
      chosen = chosen.toLowerCase();
    }
    if (isChristmasEvent && (state.equals("idle") || state.equals("kind")) && random(1.0) < 0.45) {
      pool = xmasPhrases;
    }
    if (isHalloweenEvent && (state.equals("idle") || state.equals("kind")) && random(1.0) < 0.45) {
      pool = hwPhrases;
    }
    speechText = chosen;
    speechUntil = millis() + 2100;
  }
  void reactToPowerUp(int type) {
    String[] pool;
    String bubbleState = "kind";

    if (type == 0 || type == 4) {
      // +10% or +50% Add Orbs
      pool = new String[] { "free digits", "yum", "growing!", "nice boost", "stonks" };
    } else if (type == 1 || type == 5) {
      // x1.5 or x2 Multiply Orbs
      pool = new String[] { "BIG MULTI", "huge gains", "x2 lets go!!", "im huge now", "math power" };
      bubbleState = "hunting";
    } else if (type == 2) {
      // SPD Speed Boost
      pool = new String[] { "nyoom", "im fast as heck", "cant touch me", "turbo mode", "gotta go fast" };
      bubbleState = "taunting";
    } else if (type == 3) {
      // Rare FIB Orb
      pool = new String[] { "FIBONACCI!!", "RARE FIB!", "golden sequence", "jackpot!!", "prev + now = OP" };
      bubbleState = "taunting";
    } else if (type == 6) {
      // RPD Rapid-Fire
      pool = new String[] { "pew pew pew!", "rapid fire!!", "fear me", "unloading", "bRRRRRt" };
      bubbleState = "hunting";
    } else if (type == 7) {
      // SHD Shield
      pool = new String[] { "cant hurt me", "shielded up", "try shooting me now", "deflect time", "safe :)" };
      bubbleState = "kind";
    } else if (type == 8) {
      // ACID Power-Down
      pool = new String[] { "ew acid!!", "ow my digits", "why is that green", "im melting!!", "rip my number" };
      bubbleState = "scared";
    } else if (type == 9) {
      // type == 9: PHI Golden Ratio
      pool = new String[] { "1.618!!", "golden ratio!", "ooh phi", "aesthetic math", "shiny phi" };
      bubbleState = "kind";
    } else if (type == 10) {
      // PI Circle-Nova Orb
      pool = new String[] { "3.14159!!", "circle blast!", "2 pi nova!!", "eat geometry", "watch out!!" };
      bubbleState = "hunting";
    } else if (type == 11) {
      pool = new String[] { "a present!!", "merry xmas to me!", "ooh gift box!", "santa likes me :)" };
      bubbleState = "kind";
    } else {
      pool = new String[] { "trick or treat!!", "ooh candy!", "spooky snack", "boo!! candy!" };
      bubbleState = "taunting";
    }

    String chosen = pool[int(random(pool.length))];
    if (random(1.0) < 0.75) {
      chosen = chosen.toLowerCase();
    }

    speechText = chosen;
    lastSpokenState = bubbleState;
    speechUntil = millis() + 2200;
  }
  void triggerTaunt() {
    if (aggro <= 0.05 || isApologizing()) return;
    if (!isTaunting()) {
      sayForState("taunting");
      lastSpokenState = "taunting";
    }
    speechUntil = millis() + 1800;
    happyUntil = millis() + 700;
  }
  void triggerApology() {
    if (isApologizing()) return;
    apologizingUntil = millis() + 2600;
    happyUntil = 0;
    angryUntil = 0;
    sayForState("apology");
    lastSpokenState = "apology";
    speechUntil = millis() + 2500;
  }
  boolean isTaunting() {
    return millis() < speechUntil && lastSpokenState.equals("taunting") && aggro > 0.05 && !isApologizing();
  }
  boolean isApologizing() {
    return millis() < apologizingUntil;
  }
  @Override
    void display() {
    super.display();
    if (millis() < speechUntil && speechText.length() > 0) {
      drawSpeechBubble(x, y - 56, speechText, lastSpokenState);
    }
  }
}
