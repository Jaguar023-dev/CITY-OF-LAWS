using UnityEngine;
using UnityEngine.InputSystem;

/// <summary>
/// Camera-relative movement for Jaguar. The left side of the screen acts as a
/// virtual movement stick; keyboard and gamepad remain available in the Editor.
/// Uses the new Input System on Android and desktop.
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
    private readonly int speedParameter = Animator.StringToHash("Speed");
    private bool hasSpeedParameter;
    private bool hasDirectionParameter;
    private readonly int directionParameter = Animator.StringToHash("Direction");

    private void Awake()
    {
        characterController = GetComponent<CharacterController>();
        if (cameraTransform == null && Camera.main != null)
            cameraTransform = Camera.main.transform;
        TryBindAnimator();
    }

    private void Update()
    {
        TryBindAnimator();
        ReadMovementInput();

        Vector3 forward = cameraTransform != null ? cameraTransform.forward : transform.forward;
        Vector3 right = cameraTransform != null ? cameraTransform.right : transform.right;
        forward.y = 0f;
        right.y = 0f;
        forward.Normalize();
        right.Normalize();

        Vector3 direction = Vector3.ClampMagnitude(forward * moveInput.y + right * moveInput.x, 1f);
        bool sprinting = moveFingerId == -1 && Keyboard.current != null && Keyboard.current.leftShiftKey.isPressed;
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

        if (characterAnimator != null)
        {
            if (hasSpeedParameter)
                characterAnimator.SetFloat(speedParameter, direction.magnitude > 0.05f ? (sprinting ? 1f : 0.65f) : 0f, 0.12f, Time.deltaTime);
            if (hasDirectionParameter)
            {
                Vector3 localDirection = transform.InverseTransformDirection(direction);
                characterAnimator.SetFloat(directionParameter, Mathf.Clamp(localDirection.x, -1f, 1f), 0.12f, Time.deltaTime);
            }
        }
    }

    private void TryBindAnimator()
    {
        if (characterAnimator != null)
            return;
        characterAnimator = GetComponentInChildren<Animator>(true);
        if (characterAnimator == null)
            return;

        foreach (var parameter in characterAnimator.parameters)
        {
            if (parameter.nameHash == speedParameter && parameter.type == AnimatorControllerParameterType.Float)
                hasSpeedParameter = true;
            if (parameter.nameHash == directionParameter && parameter.type == AnimatorControllerParameterType.Float)
                hasDirectionParameter = true;
        }
        characterAnimator.applyRootMotion = false;
    }

    private void ReadMovementInput()
    {
        var touchscreen = Touchscreen.current;
        if (touchscreen != null)
        {
            foreach (var touch in touchscreen.touches)
            {
                int id = touch.touchId.ReadValue();
                Vector2 position = touch.position.ReadValue();

                if (touch.press.wasPressedThisFrame && moveFingerId == -1 && position.x <= Screen.width * 0.48f)
                {
                    moveFingerId = id;
                    moveFingerOrigin = position;
                }

                if (id != moveFingerId)
                    continue;

                if (touch.press.wasReleasedThisFrame || !touch.press.isPressed)
                {
                    moveFingerId = -1;
                    moveInput = Vector2.zero;
                    continue;
                }

                Vector2 displacement = (position - moveFingerOrigin) / Mathf.Max(1f, touchRadiusPixels);
                moveInput = Vector2.ClampMagnitude(displacement, 1f);
            }
        }

        if (moveFingerId != -1)
            return;

        Vector2 keyboardInput = Vector2.zero;
        if (Keyboard.current != null)
        {
            if (Keyboard.current.aKey.isPressed || Keyboard.current.leftArrowKey.isPressed) keyboardInput.x -= 1f;
            if (Keyboard.current.dKey.isPressed || Keyboard.current.rightArrowKey.isPressed) keyboardInput.x += 1f;
            if (Keyboard.current.sKey.isPressed || Keyboard.current.downArrowKey.isPressed) keyboardInput.y -= 1f;
            if (Keyboard.current.wKey.isPressed || Keyboard.current.upArrowKey.isPressed) keyboardInput.y += 1f;
        }

        if (Gamepad.current != null && Gamepad.current.leftStick.ReadValue().sqrMagnitude > keyboardInput.sqrMagnitude)
            keyboardInput = Gamepad.current.leftStick.ReadValue();

        moveInput = Vector2.ClampMagnitude(keyboardInput, 1f);
    }

    public void SetCamera(Transform cameraRig)
    {
        cameraTransform = cameraRig;
    }
}
