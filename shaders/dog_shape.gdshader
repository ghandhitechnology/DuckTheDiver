shader_type canvas_item;
render_mode unshaded;
// The Good Boy's body, as one soft mass. He is a few lines with a thickness: a back, a neck, four legs,
// a tail and a head. Every pixel asks how far away each of them is, and wherever two come close they melt
// into each other like clay. That is why he can't have a corner, a seam or a gap, however he moves.
// scripts/dog_picture.gd fills in the lines.

const int PARTS = 16;
uniform vec4 joint[128];      // Points along the lines: x, y and how thick he is there.
uniform vec4 ball[PARTS];     // A circle around the whole part (x, y, radius), and how softly it joins his back.
uniform vec4 part[PARTS];     // Its first and last joint, and what it is (see below).
uniform int parts = 0;        // Part 0 is always his back.
// 1 far leg, 2 near leg, neck or tail, 3 a tail curled in front of him, 4 lower jaw, 5 tongue, 6 head, 7 ear, 8 the ear behind his head
uniform int neck = 1;         // Which part his collar is on.
uniform float crease = 0.0;   // How clearly his near front leg stands out against his chest.
uniform float facing = 0.0;   // 1 is seen from the front. Then it has a line on both sides.
uniform float ground = 0.0;   // How far below him the ground is. More than 0 while he jumps.

uniform vec4 fur : source_color;  // His colours are in scripts/stop_dog_body.gd.
uniform vec4 shade : source_color;
uniform vec4 pink : source_color;
uniform vec4 leather : source_color;
uniform vec4 strap = vec4(0.0, 0.0, 0.0, -1.0);  // The middle of the collar, and which way his neck goes on to his head.
uniform vec2 tug = vec2(0.0);  // How far it has been pulled away from him.
uniform float worn = 1.0;      // 1 he wears it, 0 only its mark is left.

varying vec2 at;

void vertex() {
	at = VERTEX;
}

// Joins two shapes. The bigger k, the softer the place where they meet.
float melt(float a, float b, float k) {
	k = max(k, 0.01);
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// soft rounds the inside of a bend, like the back of a knee.
float dist(int i, vec2 p, float soft) {
	float best = 1000.0;
	int last = int(part[i].y);
	for (int k = int(part[i].x); k < last; k++) {
		vec2 a = joint[k].xy;
		vec2 d = joint[k + 1].xy - a;
		float h = clamp(dot(p - a, d) / max(dot(d, d), 0.01), 0.0, 1.0);
		best = melt(best, length(p - a - d * h) - mix(joint[k].z, joint[k + 1].z, h), soft);
	}
	return best;
}

struct Dog { float all; float far; float curl; float jaw; float tongue; float head; float snout; float ear; float back_ear; float back; float leg; };

Dog dog_at(vec2 p) {
	Dog d = Dog(1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0, 1000.0);
	float back = dist(0, p, 6.0);
	d.all = back;
	d.back = back;
	float trunk = back;
	d.far = back;
	for (int i = 1; i < parts; i++) {
		if (distance(p, ball[i].xy) > ball[i].z + max(ball[i].w, 4.0)) {
			continue;
		}
		int what = int(part[i].z);
		float l = dist(i, p, what <= 2 ? 3.5 : 0.0);
		if (what == 1) {
			d.far = melt(d.far, melt(back, l, ball[i].w), 3.0);
		} else if (what == 2) {
			d.all = melt(d.all, melt(back, l, ball[i].w), mix(7.0, 1.0, crease));
			d.leg = i == 4 ? l : d.leg;
			trunk = i == neck ? melt(back, l, ball[i].w) : trunk;
		} else if (what == 3) {
			d.curl = min(d.curl, l);
		} else if (what == 4) {
			d.jaw = min(d.jaw, l);
		} else if (what == 5) {
			d.tongue = min(d.tongue, l);
		} else if (what == 6) {
			d.head = melt(d.head, l, ball[i].w);
			d.snout = l;  // It comes after the skull.
		} else if (what == 7) {
			d.ear = min(d.ear, l);
		} else {
			d.back_ear = min(d.back_ear, l);
		}
	}
	d.all = min(d.all, melt(trunk, d.head, 9.0));  // Only his neck grows into his head, never a paw.
	// He never sinks into the ground. He spreads out on it, and his edges stay round.
	d.all = -melt(-d.all, ground - p.y, 5.0);
	d.far = -melt(-d.far, ground - p.y, 5.0);
	d.head = -melt(-d.head, ground - p.y, 5.0);
	d.curl = -melt(-d.curl, ground - p.y, 4.0);
	return d;
}

// The collar goes round his neck, so it bends, and it ends where he does.
float band(vec2 q, float wide) {
	q -= strap.xy;
	float down = dot(q, vec2(-strap.w, strap.z));
	float along = -dot(q, strap.zw);
	return abs(along) < 8.0 ? abs(along - 2.6 + down * down * 0.018) - wide : 100.0;
}

void fragment() {
	Dog d = dog_at(at);
	Dog below = d;  // What is a little further down. Only near an edge can that be something else.
	if (min(abs(d.all), min(abs(d.head), abs(d.curl))) < 3.5) {
		below = dog_at(at + vec2(0.0, 3.0));
	}
	vec4 c = vec4(0.0);
	if (d.back_ear < 0.0 || d.far < 0.0) {
		c = shade;
	}
	if (d.all < 0.0) {
		c = below.all > 0.0 ? shade : fur;
		// From the front only between his paws, or he would look like two pieces.
		float fine = max(crease * 2.4 * min(1.0, 1.4 + d.back / 14.0), facing * 2.2 * smoothstep(-40.0, -12.0, at.y));
		if (d.leg > 0.0 && d.leg < fine && (facing > 0.3 || dist(4, at + vec2(0.0, 1.0), 3.5) > d.leg)) {
			c = shade;  // A line that runs out inside him.
		}
	}
	if (d.all < 4.0) {
		if ((worn < 0.5 || tug != vec2(0.0)) && band(at, 2.0) < 0.0 && dist(neck, at, 6.0) < 0.0) {
			c = shade;
		}
		if (worn > 0.5 && band(at - tug, 3.0) < 0.0 && dist(neck, at - tug, 6.0) < 0.7) {
			c = leather;
		}
	}
	if (d.curl < 0.0) {
		c = below.curl > 0.5 ? shade : fur;
	}
	if (d.jaw < 0.0) {
		c = shade;
	}
	if (d.tongue < 0.0) {
		c = pink;
	}
	if (d.head < 0.0) {
		c = below.head > 1.0 + max(0.0, d.snout) * 0.5 ? shade : fur;  // The line of his chin, which fades towards his ear.
	}
	if (d.ear < 0.0) {
		c = shade;
	}
	COLOR = c;
}
