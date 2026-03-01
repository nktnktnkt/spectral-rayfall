
// Example Pixel Shader

// uniform float exampleUniform;

uniform vec2 uOrigin;
uniform float uDelta;
uniform float uOriginBias;
uniform float uScreenSpaceStep;
uniform float uMaxSpeed;
uniform vec2 uWorldBounds;
uniform vec2 uRes;
uniform float uAvoidThreshold;
uniform float uAvoidDistance;



layout(location = 0) out vec4 oPos;
layout(location = 1) out vec4 oVel;
layout(location = 2) out vec4 oKinect;

//defining input texture locations
#define POS 0
#define VEL 1
#define KINECT 2

//agent struct
struct Agent{
	vec3 pos;
	vec2 vel;
	vec3 kinPos;
};

Agent readAgent(vec2 uv){
	Agent a;
	a.pos = texture(sTD2DInputs[POS], uv).rgb;
	a.vel = texture(sTD2DInputs[VEL], uv).rg;
	return a;
}

Agent readKinect(vec2 uv){
	Agent b;
	b.kinPos = texture(sTD2DInputs[KINECT], uv).rgb;
	return b;

}

void seekOrigin(inout Agent a){
	vec2 dir = a.pos.xy - uOrigin;
	a.vel += normalize(dir) * uDelta * uOriginBias * uScreenSpaceStep;
	a.vel.y += -.030;
}

void avoidWorldBounds(inout Agent a){
	vec2 projPos = a.pos.xy + normalize(a.vel) * uDelta * uScreenSpaceStep;
	if(projPos.x < -uWorldBounds.x || projPos.x > uWorldBounds.x){
		a.pos.xy = uOrigin;
	}
	if(projPos.y < -uWorldBounds.y){
		//a.vel.y *= -1;
		a.pos.xy = uOrigin;
	}
}

void avoidKinect(inout Agent a){


}

void avoidAgents(inout Agent a){
	for(float i=0.0; i<uRes.x; i++){
		for(float j=0.0; j<uRes.y; j++){
			vec2 uv = vec2(i,j) + vec2(0.5);
			uv /= uRes;

			Agent other = readAgent(uv);

			vec2 dir = other.pos.xy - a.pos.xy;
			float dist = length(dir);

			if(dist < 0.0001 || dist * dist > uAvoidDistance * uAvoidDistance){
				continue;
			}
			else{
				float pct = dist * dist / uAvoidDistance * uAvoidDistance;
				pct = uAvoidThreshold / pct - 1.0;
				a.vel -= normalize(dir) * uDelta * pct * uScreenSpaceStep;
			}

		}
	}
}

void updateVel(inout Agent a){
	avoidKinect(a);
	seekOrigin(a);
	avoidWorldBounds(a);
	avoidAgents(a);
	if(length(a.vel) > uMaxSpeed){
		a.vel = normalize(a.vel) * uMaxSpeed;
	}
	oVel = TDOutputSwizzle(vec4(a.vel, 0, 1));
}
 
void main()
{
	Agent me = readAgent(vUV.st);
	Agent kinectRead = readKinect(vUV.st);
	updateVel(me);
	oPos = TDOutputSwizzle(vec4(me.pos.xy + me.vel * uDelta * uScreenSpaceStep, me.pos.z, 1));
}
