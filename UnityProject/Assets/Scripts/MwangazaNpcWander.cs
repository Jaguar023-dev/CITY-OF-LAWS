using UnityEngine;
using UnityEngine.AI;

/// <summary>
/// Lightweight offline pedestrian behaviour for Mwangaza City.
/// NPCs use their imported rig/animations when the GLB importer supplies an
/// Animator Controller with a float Speed parameter. Movement never requires
/// a network service.
/// </summary>
[DisallowMultipleComponent]
[RequireComponent(typeof(NavMeshAgent))]
public sealed class MwangazaNpcWander : MonoBehaviour
{
    [SerializeField, Min(0.5f)] private float roamRadius = 3.2f;
    [SerializeField, Min(0.2f)] private float walkSpeed = 1.15f;
    [SerializeField, Min(0.1f)] private float pauseMin = 1.5f;
    [SerializeField, Min(0.1f)] private float pauseMax = 5f;

    private NavMeshAgent agent;
    private Animator animator;
    private int speedHash;
    private bool hasSpeed;
    private Vector3 home;
    private float pauseUntil;
    private float nextDestinationTime;

    private void Start()
    {
        agent = GetComponent<NavMeshAgent>();
        animator = GetComponentInChildren<Animator>(true);
        home = transform.position;
        agent.speed = walkSpeed;
        agent.angularSpeed = 240f;
        agent.acceleration = 5f;
        agent.stoppingDistance = 0.25f;
        agent.autoBraking = true;

        if (animator != null && animator.runtimeAnimatorController != null)
        {
            speedHash = Animator.StringToHash("Speed");
            foreach (var parameter in animator.parameters)
            {
                if (parameter.nameHash == speedHash && parameter.type == AnimatorControllerParameterType.Float)
                {
                    hasSpeed = true;
                    break;
                }
            }
            animator.applyRootMotion = false;
        }
        pauseUntil = Time.time + Random.Range(0.4f, 2.5f);
    }

    private void Update()
    {
        if (agent == null || !agent.isOnNavMesh)
            return;

        if (Time.time >= pauseUntil && (agent.pathPending == false) &&
            (agent.remainingDistance <= agent.stoppingDistance || !agent.hasPath) &&
            Time.time >= nextDestinationTime)
        {
            Vector2 offset = Random.insideUnitCircle * roamRadius;
            Vector3 candidate = home + new Vector3(offset.x, 0f, offset.y);
            if (NavMesh.SamplePosition(candidate, out NavMeshHit hit, roamRadius + 1.5f, NavMesh.AllAreas))
            {
                agent.SetDestination(hit.position);
                nextDestinationTime = Time.time + 0.4f;
                pauseUntil = Time.time + Random.Range(pauseMin, pauseMax);
            }
        }

        if (animator != null && hasSpeed)
            animator.SetFloat(speedHash, agent.velocity.magnitude, 0.15f, Time.deltaTime);
    }
}
