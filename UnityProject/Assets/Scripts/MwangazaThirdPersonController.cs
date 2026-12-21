using UnityEngine;

/// <summary>
/// Camera-relative movement for Jaguar. The left side of the screen acts as a
/// virtual movement stick; keyboard axes remain available in the Editor.
/// </summary>
[RequireComponent(typeof(CharacterController))]
public sealed class MwangazaThirdPersonController : MonoBehaviour
{
    [SerializeField] private Transform cameraTransform;
    [SerializeField, Min(0.1f)] private float walkSpeed = 4.2f;
    [SerializeField, Min(0.1f)] private float sprintSpeed = 6.2f;
    [SerializeField, Min(0.01f)] private float turnSharpness = 12f;
    [SerializeField] private float gravity = -22f;
    [SerializeField] private float touchRadiusPixels = 115f;

    private CharacterController characterController;
    private Animator characterAnimator;
    private Vector2 moveInput;
    private int moveFingerId = -1;
    private Vector2 moveFingerOrigin;
    private float verticalSpeed;
    private int speedParameter = Animator.StringToHash("Speed");
    private bool hasSpeedParameter;

    private void Awake()
    {
        characterController = GetComponent<CharacterController>();
        characterAnimator = GetComponentInChildren<Animator>(true);
        if (cameraTransform == null && Camera.main != null)
            cameraTransform = Camera.main.transform;

        if (characterAnimator != null)
        {
            foreach (var parameter in characterAnimator.parameters)
            {
                if (parameter.nameHash == speedParameter && parameter.type == AnimatorControllerParameterType.Float)
                {
                    hasSpeedParameter = true;
                    break;
                }
            }
            characterAnimator.applyRootMotion = false;
        }
    }

    private void Update()
    {
        ReadMovementInput();

        Vector3 forward = cameraTransform != null ? cameraTransform.forward : transform.forward;
        Vector3 right = cameraTransform != null ? cameraTransform.right : transform.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = Vector3.ClampMagnitude(forward * moveInput.y + right * moveInput.x, 1f);
        bool sprinting = Input.touchCount == 0 && Input.GetKey(KeyCode.LeftShift);
        float speed = sprinting ? sprintSpeed : walkSpeed;

        if (characterController.isGrounded && verticalSpeed < 0f)
            verticalSpeed = -2f;
        verticalSpeed += gravity * Time.deltaTime;

        Vector3 velocity = direction * speed;
        velocity.y = verticalSpeed;
        characterController.Move(velocity * Time.deltaTime);

        if (direction.sqrMagnitude > 0.001f)
        {
            Quaternion targetRotation = Quaternion.LookRotation(direction, Vector3.up);
            transform.rotation = Quaternion.Slerp(transform.rotation, targetRotation, turnSharpness * Time.deltaTime);
        }

        if (characterAnimator != null && hasSpeedParameter)
            characterAnimator.SetFloat(speedParameter, direction.magnitude * (sprinting ? 1.5f : 1f), 0.12f, Time.deltaTime);
    }

    private void ReadMovementInput()
    {
        if (Input.touchCount == 0)
        {
            moveFingerId = -1;
            moveInput = new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            moveInput = Vector2.ClampMagnitude(moveInput, 1f);
            return;
        }

        for (int i = 0; i < Input.touchCount; i++)
        {
            Touch touch = Input.GetTouch(i);
            if (touch.phase == TouchPhase.Began && moveFingerId == -1 && touch.position.x <= Screen.width * 0.48f)
            {
                moveFingerId = touch.fingerId;
                moveFingerOrigin = touch.position;
            }

            if (touch.fingerId != moveFingerId)
                continue;

            if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled)
            {
                moveFingerId = -1;
                moveInput = Vector2.zero;
                continue;
            }

            Vector2 displacement = (touch.position - moveFingerOrigin) / Mathf.Max(1f, touchRadiusPixels);
            moveInput = Vector2.ClampMagnitude(displacement, 1f);
        }
    }

    public void SetCamera(Transform cameraRig)
    {
        cameraTransform = cameraRig;
    }
}
