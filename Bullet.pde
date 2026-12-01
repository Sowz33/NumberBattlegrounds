class Bullet {
  float x, y, vx, vy;
  BigInteger damage;
  Player owner;

  Bullet(float x, float y, float angle, BigInteger damage, Player owner) {
    this.x = x;
    this.y = y;
    this.vx = cos(angle) * 10;
    this.vy = sin(angle) * 10;
    this.damage = damage;
    this.owner = owner;
  }

  void update() {
    x += vx;
    y += vy;
  }

  // Deflects the bullet outward from a shield and transfers ownership to the defender!
  void deflectFrom(Player defender) {
    float speed = sqrt(vx * vx + vy * vy);
    float bounceAngle = atan2(y - defender.y, x - defender.x);

    this.vx = cos(bounceAngle) * speed;
    this.vy = sin(bounceAngle) * speed;
    this.owner = defender;

    // Push bullet just outside the shield ring so it doesn't collide twice in a row
    this.x = defender.x + cos(bounceAngle) * 54;
    this.y = defender.y + sin(bounceAngle) * 54;
  }

  void display() {
    if (isChristmasEvent) {
      // Fluffy white snowball with an icy-blue shadow & highlight
      fill(245, 252, 255);
      stroke(#5eb8e6);
      strokeWeight(2);
      ellipse(x, y, 14, 14);
      noStroke();
      fill(190, 232, 255, 180);
      ellipse(x + 2, y + 2, 7, 7);
    } else if (isHalloweenEvent) {
      // Glowing spectral pumpkin-orange orb
      fill(#ff7518);
      stroke(#ffd633);
      strokeWeight(2);
      ellipse(x, y, 13, 13);
    } else {
      int leadDigit = damage.toString().charAt(0) - '0';
      fill(digitColors[leadDigit]);
      stroke(0);
      strokeWeight(1.5);
      ellipse(x, y, 12, 12);
    }
  }

  boolean isOffscreen() {
    return x < 0 || x > ARENA_W || y < 0 || y > ARENA_H;
  }
}
